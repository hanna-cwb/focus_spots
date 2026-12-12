import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class Spot {
  const Spot({
    required this.name,
    required this.radius,
    required this.shared,
    this.icon = Icons.place,
    this.latitude,
    this.longitude,
  });

  Spot.fromMap(Map<String, dynamic> map)
      : name = map['name'],
        radius = map['radius'].toDouble(),
        shared = map['shared'],
        icon = Icons.place,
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
  final IconData icon;
  final double? latitude;
  final double? longitude;
}

class Friend {
  const Friend(this.name, {this.spot, this.minutes = 0});

  final String name;
  final String? spot; // null = offline
  final int minutes;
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
