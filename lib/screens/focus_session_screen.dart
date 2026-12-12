import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../app_state.dart';
import '../models.dart';
import '../pickup_detector.dart';
import 'session_end_screen.dart';

/// Running session: shows the timer and counts pickups.
class FocusSessionScreen extends StatefulWidget {
  const FocusSessionScreen({super.key, required this.state});

  final AppState state;

  @override
  State<FocusSessionScreen> createState() => _FocusSessionScreenState();
}

class _FocusSessionScreenState extends State<FocusSessionScreen> {
  late final _detector = PickupDetector(onPickup: _onPickup);
  final _start = DateTime.now();
  late final String _spotName = widget.state.currentSpot?.name ?? 'No spot';
  late final Timer _timer;
  late final StreamSubscription<AccelerometerEvent> _accelerometer;
  late final StreamSubscription<GyroscopeEvent> _gyroscope;

  @override
  void initState() {
    super.initState();
    widget.state.startStudying();
    WakelockPlus.enable(); // a locked phone would stop the sensors
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));

    // Errors are ignored because the simulator has no motion sensors.
    const interval = SensorInterval.gameInterval;
    _accelerometer = accelerometerEventStream(samplingPeriod: interval).listen(
        (e) => _detector.onAccelerometer(e.x, e.y, e.z),
        onError: (_) {});
    _gyroscope = gyroscopeEventStream(samplingPeriod: interval).listen(
        (e) => _detector.onGyroscope(e.x, e.y, e.z),
        onError: (_) {});
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    _timer.cancel();
    _accelerometer.cancel();
    _gyroscope.cancel();
    super.dispose();
  }

  void _onPickup() {
    if (widget.state.vibrate) HapticFeedback.vibrate();
    setState(() {});
  }

  void _end() {
    widget.state.stopStudying();
    final end = DateTime.now();
    var pickups = _detector.pickups;
    // Picking up the phone to tap "End" does not count.
    final last = _detector.lastPickup;
    if (last != null && end.difference(last).inSeconds < 5) pickups--;

    final session = FocusSession(
        spotName: _spotName, start: _start, end: end, pickups: pickups);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => SessionEndScreen(state: widget.state, session: session),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = DateTime.now().difference(_start);
    final last = _detector.lastPickup;
    // The screen turns red for a few seconds after each pickup.
    final justPickedUp =
        last != null && DateTime.now().difference(last).inSeconds < 4;
    final clock = elapsed.toString().split('.').first; // h:mm:ss

    return PopScope(
      canPop: false, // leave only via "End"
      child: Theme(
        data: ThemeData(colorSchemeSeed: Colors.teal, brightness: Brightness.dark),
        child: Scaffold(
          backgroundColor: justPickedUp ? Colors.red.shade900 : null,
          appBar: AppBar(
            title: const Text('Focus mode'),
            automaticallyImplyLeading: false,
          ),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.square(
                      dimension: 240,
                      child: CircularProgressIndicator(
                        value: elapsed.inSeconds / (widget.state.goalMinutes * 60),
                        backgroundColor: Colors.white12,
                      ),
                    ),
                    Text(clock, style: const TextStyle(fontSize: 48)),
                  ],
                ),
                const SizedBox(height: 32),
                Text(_spotName),
                const SizedBox(height: 16),
                const Icon(Icons.back_hand, size: 32),
                Text('${_detector.pickups}',
                    style: const TextStyle(
                        fontSize: 56, fontWeight: FontWeight.bold)),
                Text(_detector.pickups == 1 ? 'Pickup' : 'Pickups'),
                const SizedBox(height: 16),
                Text(justPickedUp
                    ? 'Pickup detected! Put your phone down again.'
                    : 'Put your phone down with the screen facing up.'),
                const SizedBox(height: 32),
                FilledButton(onPressed: _end, child: const Text('End')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
