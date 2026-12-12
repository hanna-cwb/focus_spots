import 'dart:math';

/// Counts a pickup when the phone moves after lying flat and still for 1.5 s.
/// It has to be put down again before the next pickup counts.
class PickupDetector {
  PickupDetector({required this.onPickup});

  final void Function() onPickup;
  int pickups = 0;
  DateTime? lastPickup;

  double _rotation = 0;
  DateTime? _stillSince;
  bool _armed = false;

  /// Gyroscope values in rad/s.
  void onGyroscope(double x, double y, double z) => _rotation = _length(x, y, z);

  /// Accelerometer values in m/s².
  void onAccelerometer(double x, double y, double z) {
    final now = DateTime.now();
    final moving = (_length(x, y, z) - 9.81).abs() > 1.5 || _rotation > 0.8;
    final flat = z.abs() > 8.5; // gravity acts almost only on the z-axis

    if (moving && _armed) {
      pickups++;
      lastPickup = now;
      _armed = false;
      onPickup();
    }
    if (moving || !flat) {
      _stillSince = null;
      return;
    }
    _stillSince ??= now;
    if (now.difference(_stillSince!).inMilliseconds >= 1500) _armed = true;
  }

  double _length(double x, double y, double z) => sqrt(x * x + y * y + z * z);
}
