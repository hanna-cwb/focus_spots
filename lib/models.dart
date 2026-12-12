import 'package:cloud_firestore/cloud_firestore.dart';

class Spot {
  const Spot({
    required this.name,
    required this.radius,
    required this.shared,
    this.latitude,
    this.longitude,
  });

  Spot.fromMap(Map<String, dynamic> map)
      : name = map['name'],
        radius = map['radius'].toDouble(),
        shared = map['shared'],
        latitude = map['latitude'],
        longitude = map['longitude'];

  Map<String, dynamic> toMap() => {
        'name': name,
        'radius': radius,
        'shared': shared,
        'latitude': latitude,
        'longitude': longitude,
      };

  final String name;
  final double radius; // in meters
  final bool shared;
  final double? latitude;
  final double? longitude;
}

class Friend {
  Friend.fromMap(this.id, Map<String, dynamic> map)
      : name = (map['name'] ?? '') == '' ? 'No name' : map['name'],
        studyingAt = map['studyingAt'],
        studyingSince = (map['studyingSince'] as Timestamp?)?.toDate(),
        weekMinutes = map['weekMinutes'] ?? 0,
        weekStart = (map['weekStart'] as Timestamp?)?.toDate() ?? DateTime(0);

  final String id;
  final String name;
  final String? studyingAt; // null = private spot
  final DateTime? studyingSince; // null = offline
  final int weekMinutes;
  final DateTime weekStart;

  int get studyingMinutes =>
      studyingSince == null ? 0 : DateTime.now().difference(studyingSince!).inMinutes;

  /// After 4 hours the app was probably closed during a session.
  bool get isStudying => studyingSince != null && studyingMinutes < 4 * 60;
}

class FocusSession {
  const FocusSession({
    required this.spotName,
    required this.start,
    required this.end,
    required this.pickups,
  });

  FocusSession.fromMap(Map<String, dynamic> map)
      : spotName = map['spotName'],
        start = (map['start'] as Timestamp).toDate(),
        end = (map['end'] as Timestamp).toDate(),
        pickups = map['pickups'];

  Map<String, dynamic> toMap() => {
        'spotName': spotName,
        'start': start,
        'end': end,
        'pickups': pickups,
      };

  final String spotName;
  final DateTime start;
  final DateTime end;
  final int pickups;

  Duration get duration => end.difference(start);
}

int sumMinutes(Iterable<FocusSession> sessions) =>
    sessions.fold(0, (total, s) => total + s.duration.inMinutes);

int sumPickups(Iterable<FocusSession> sessions) =>
    sessions.fold(0, (total, s) => total + s.pickups);

/// 380 -> "6 h 20 min"
String formatMinutes(int minutes) =>
    minutes < 60 ? '$minutes min' : '${minutes ~/ 60} h ${minutes % 60} min';

String formatPickups(int count) => count == 1 ? '1 pickup' : '$count pickups';
