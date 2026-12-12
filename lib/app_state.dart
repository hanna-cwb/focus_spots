import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Data shared by all screens. Own spots and sessions are stored in Firestore,
/// the entries in the lists below are demo data.
class AppState extends ChangeNotifier {
  final List<Spot> spots = [
    const Spot(name: 'Library', radius: 100, shared: true, icon: Icons.menu_book),
    const Spot(name: 'Campus Café', radius: 75, shared: true, icon: Icons.local_cafe),
    const Spot(name: 'Home', radius: 50, shared: false, icon: Icons.home),
  ];

  final List<Friend> friends = const [
    Friend('Mia', spot: 'Library', minutes: 40),
    Friend('Jonas', spot: 'Campus Café', minutes: 25),
    Friend('Lea', spot: 'Library', minutes: 12),
    Friend('Alex'),
  ];

  final String friendCode = '619382';

  final List<FocusSession> sessions = [
    _demoSession(33, 15, 'Library', 90, 4),
    _demoSession(30, 10, 'Home', 50, 5),
    _demoSession(12, 19, 'Home', 40, 6),
    _demoSession(9, 9, 'Library', 110, 2),
    _demoSession(8, 14, 'Campus Café', 60, 5),
    _demoSession(5, 10, 'Library', 60, 1),
    _demoSession(4, 13, 'Campus Café', 75, 4),
    _demoSession(3, 20, 'Home', 45, 3),
    _demoSession(2, 9, 'Library', 80, 1),
    _demoSession(1, 14, 'Library', 120, 3),
  ];

  // Profile and settings, stored on the phone.
  String name = '';
  Uint8List? photo;
  int goalMinutes = 30;
  bool vibrate = true;

  bool cloudConnected = false;

  Spot? currentSpot;
  StreamSubscription<Position>? _positions;

  List<FocusSession> get weekSessions {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day - now.weekday + 1);
    return sessions.where((s) => !s.start.isBefore(monday)).toList();
  }

  /// Weekly focus minutes per person, best first.
  List<MapEntry<String, int>> get ranking =>
      {'Mia': 490, 'You': sumMinutes(weekSessions), 'Jonas': 345}.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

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
  }

  static FocusSession _demoSession(
      int daysAgo, int hour, String spot, int minutes, int pickups) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day - daysAgo, hour);
    return FocusSession(
      spotName: spot,
      start: start,
      end: start.add(Duration(minutes: minutes)),
      pickups: pickups,
    );
  }

  /// Every user has an own document. The anonymous login happens only once.
  Future<DocumentReference<Map<String, dynamic>>> _userDocument() async {
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser ?? (await auth.signInAnonymously()).user!;
    return FirebaseFirestore.instance.collection('users').doc(user.uid);
  }

  Future<void> loadFromCloud() async {
    try {
      final user = await _userDocument();
      final savedSpots = await user.collection('spots').get();
      final savedSessions = await user.collection('sessions').get();
      spots.addAll(savedSpots.docs.map((doc) => Spot.fromMap(doc.data())));
      sessions.addAll(
          savedSessions.docs.map((doc) => FocusSession.fromMap(doc.data())));
      cloudConnected = true;
    } catch (e) {
      debugPrint('Loading from Firestore failed: $e');
    }
    notifyListeners();

    // Check again if the user is at one of the loaded spots.
    if (!locationOn) return;
    final position = await Geolocator.getLastKnownPosition();
    if (position != null) _updateCurrentSpot(position);
  }

  Future<void> _saveToCloud(String collection, Map<String, dynamic> data) async {
    try {
      final user = await _userDocument();
      await user.collection(collection).add(data);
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
      currentSpot = spots.first; // demo spot until GPS finds a saved one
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
    if (located.isEmpty) return; // demo spots have no coordinates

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
    super.dispose();
  }
}
