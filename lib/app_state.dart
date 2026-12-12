import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Data shared by all screens, stored in Firestore.
class AppState extends ChangeNotifier {
  final List<Spot> spots = [];
  final List<FocusSession> sessions = [];

  String friendCode = '';
  List<String> _friendIds = []; // people who may see my profile
  List<Friend> _addedMe = []; // people whose profile I may see

  // Profile and settings, stored on the phone.
  String name = '';
  Uint8List? photo;
  int goalMinutes = 30;
  bool vibrate = true;

  bool cloudConnected = false;

  Spot? currentSpot;
  StreamSubscription<Position>? _positions;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _profiles;

  DateTime get _monday {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - now.weekday + 1);
  }

  List<FocusSession> get weekSessions =>
      sessions.where((s) => !s.start.isBefore(_monday)).toList();

  /// Friends have added each other. If only the other person did it,
  /// it is an open request.
  List<Friend> get friends =>
      _addedMe.where((f) => _friendIds.contains(f.id)).toList();
  List<Friend> get requests =>
      _addedMe.where((f) => !_friendIds.contains(f.id)).toList();

  /// Weekly focus minutes per person, best first.
  List<({String name, int minutes})> get ranking => [
        (name: 'You', minutes: sumMinutes(weekSessions)),
        for (final friend in friends)
          (
            name: friend.name,
            minutes: friend.weekStart.isBefore(_monday) ? 0 : friend.weekMinutes,
          ),
      ]..sort((a, b) => b.minutes.compareTo(a.minutes));

  void addSpot(Spot spot) {
    spots.add(spot);
    if (spot.latitude != null) currentSpot = spot;
    notifyListeners();
    _saveToCloud('spots', spot.toMap());
  }

  void addSession(FocusSession session) {
    sessions.add(session);
    notifyListeners();
    _saveToCloud('sessions', session.toMap());
    _updateProfile({
      'weekMinutes': sumMinutes(weekSessions),
      'weekStart': _monday,
    });
  }

  /// Shows friends that I am studying, the name only for shared spots.
  void startStudying() {
    final spot = currentSpot;
    _updateProfile({
      'studyingAt': spot != null && spot.shared ? spot.name : null,
      'studyingSince': DateTime.now(),
    });
  }

  void stopStudying() => _updateProfile({'studyingSince': null});

  /// Sends a request. Returns false if the code does not exist or is my own.
  Future<bool> addFriend(String code) async {
    final doc = await _db.collection('friendCodes').doc(code).get();
    if (!doc.exists || doc['uid'] == await _userId()) return false;
    await acceptFriend(doc['uid']);
    return true;
  }

  Future<void> acceptFriend(String id) async {
    _friendIds.add(id);
    notifyListeners();
    await _updateProfile({'friends': FieldValue.arrayUnion([id])});
  }

  Future<void> removeFriend(String id) async {
    _friendIds.remove(id);
    notifyListeners();
    await _updateProfile({'friends': FieldValue.arrayRemove([id])});
  }

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// The anonymous login happens only once.
  Future<String> _userId() async {
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser ?? (await auth.signInAnonymously()).user!;
    return user.uid;
  }

  Future<void> loadFromCloud() async {
    try {
      final id = await _userId();
      final user = _db.collection('users').doc(id);
      final savedSpots = await user.collection('spots').get();
      final savedSessions = await user.collection('sessions').get();
      spots.addAll(savedSpots.docs.map((doc) => Spot.fromMap(doc.data())));
      sessions.addAll(
          savedSessions.docs.map((doc) => FocusSession.fromMap(doc.data())));
      cloudConnected = true;
      await _loadProfile(id);
    } catch (e) {
      debugPrint('Loading from Firestore failed: $e');
    }
    notifyListeners();

    // Check again if the user is at one of the loaded spots.
    if (!locationOn) return;
    final position = await Geolocator.getLastKnownPosition();
    if (position != null) _updateCurrentSpot(position);
  }

  /// Loads the own profile and listens to everyone who added me as a friend.
  Future<void> _loadProfile(String id) async {
    final profile = (await _db.collection('profiles').doc(id).get()).data();
    _friendIds = List<String>.from(profile?['friends'] ?? []);
    if (name.isEmpty) name = profile?['name'] ?? '';
    friendCode = profile?['code'] ?? await _createFriendCode(id);
    await _updateProfile({
      'name': name,
      'code': friendCode,
      'weekMinutes': sumMinutes(weekSessions),
      'weekStart': _monday,
      'studyingSince': null,
    });

    _profiles = _db
        .collection('profiles')
        .where('friends', arrayContains: id)
        .snapshots()
        .listen((result) {
      _addedMe = [
        for (final doc in result.docs) Friend.fromMap(doc.id, doc.data()),
      ];
      notifyListeners();
    }, onError: (e) => debugPrint('Loading friends failed: $e'));
  }

  Future<String> _createFriendCode(String id) async {
    while (true) {
      final code = '${100000 + Random().nextInt(900000)}';
      final doc = _db.collection('friendCodes').doc(code);
      if ((await doc.get()).exists) continue; // already taken
      await doc.set({'uid': id});
      return code;
    }
  }

  /// Updates the part of my data that friends can see.
  Future<void> _updateProfile(Map<String, dynamic> data) async {
    try {
      final id = await _userId();
      await _db.collection('profiles').doc(id).set(data, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Updating the profile failed: $e');
    }
  }

  Future<void> _saveToCloud(String collection, Map<String, dynamic> data) async {
    try {
      final id = await _userId();
      await _db.collection('users').doc(id).collection(collection).add(data);
      cloudConnected = true;
    } catch (e) {
      debugPrint('Saving to Firestore failed: $e');
      cloudConnected = false;
    }
    notifyListeners();
  }

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    name = prefs.getString('name') ?? name;
    goalMinutes = prefs.getInt('goalMinutes') ?? goalMinutes;
    vibrate = prefs.getBool('vibrate') ?? vibrate;
    final savedPhoto = prefs.getString('photo');
    if (savedPhoto != null) photo = base64Decode(savedPhoto);
    notifyListeners();
  }

  Future<void> saveName(String newName) async {
    name = newName;
    await saveSettings();
    await _updateProfile({'name': name});
  }

  Future<void> saveSettings() async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('name', name);
    await prefs.setInt('goalMinutes', goalMinutes);
    await prefs.setBool('vibrate', vibrate);
    if (photo != null) await prefs.setString('photo', base64Encode(photo!));
  }

  /// True while the app receives GPS positions.
  bool get locationOn => _positions != null;

  /// The permission itself can only be changed by the user in iOS.
  Future<void> changeLocationAccess() async {
    if (await Geolocator.checkPermission() == LocationPermission.denied) {
      await Geolocator.requestPermission(); // never asked before: iOS pop-up
      await updateSpotDetection();
    } else {
      await Geolocator.openAppSettings();
    }
  }

  /// Starts or stops GPS, depending on the iOS permission.
  Future<void> updateSpotDetection() async {
    final permission = await Geolocator.checkPermission();
    final on = permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
    if (on == locationOn) return;

    if (on) {
      _positions = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(distanceFilter: 10),
      ).listen(_updateCurrentSpot, onError: (_) {});
    } else {
      currentSpot = null;
      _positions?.cancel();
      _positions = null;
    }
    notifyListeners();
  }

  /// Selects the nearest spot whose radius contains the position.
  void _updateCurrentSpot(Position position) {
    final located = spots.where((s) => s.latitude != null);
    Spot? nearest;
    var nearestDistance = double.infinity;
    for (final spot in located) {
      final distance = Geolocator.distanceBetween(
          position.latitude, position.longitude, spot.latitude!, spot.longitude!);
      if (distance <= spot.radius && distance < nearestDistance) {
        nearest = spot;
        nearestDistance = distance;
      }
    }
    currentSpot = nearest;
    notifyListeners();
  }

  @override
  void dispose() {
    _positions?.cancel();
    _profiles?.cancel();
    super.dispose();
  }
}
