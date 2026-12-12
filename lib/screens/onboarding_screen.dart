import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'main_screen.dart';

/// Asks for location access on the first start.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  void _openApp(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const MainScreen()),
    );
  }

  Future<void> _allow(BuildContext context) async {
    await Geolocator.requestPermission();
    if (context.mounted) _openApp(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.place,
                size: 96, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 24),
            Text('Welcome to Focus Spots',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 16),
            const Text('We need your location to recognise your study spots.',
                textAlign: TextAlign.center),
            const SizedBox(height: 48),
            FilledButton(
              onPressed: () => _allow(context),
              child: const Text('Allow location'),
            ),
            TextButton(
              onPressed: () => _openApp(context),
              child: const Text('Later'),
            ),
          ],
        ),
      ),
    );
  }
}
