import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'firebase_init.dart';
import 'screens/main_screen.dart';
import 'screens/onboarding_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initFirebase();
  final permission = await Geolocator.checkPermission();
  runApp(FocusSpotsApp(showOnboarding: permission == LocationPermission.denied));
}

class FocusSpotsApp extends StatelessWidget {
  const FocusSpotsApp({super.key, required this.showOnboarding});

  final bool showOnboarding;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Focus Spots',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.teal,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color.fromARGB(255, 1, 97, 88),
          foregroundColor: Colors.white,
        ),
      ),
      home: showOnboarding ? const OnboardingScreen() : const MainScreen(),
    );
  }
}
