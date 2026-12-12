import 'package:flutter/material.dart';

import '../app_state.dart';
import 'friends_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'spots_screen.dart';
import 'stats_screen.dart';

/// Bottom navigation with the five tabs.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final _state = AppState();
  late final AppLifecycleListener _lifecycle;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // Checks the permission again when the user returns from the iPhone settings.
    _lifecycle = AppLifecycleListener(onShow: _state.updateSpotDetection);
    _state.loadSettings().then((_) {
      _state.updateSpotDetection();
      _state.loadFromCloud();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text([
            _state.name.isEmpty ? 'Focus Spots' : 'Hi, ${_state.name}!',
            'Spots',
            'Friends',
            'Stats',
            'Profile',
          ][_tab]),
        ),
        body: [
          HomeScreen(state: _state),
          SpotsScreen(state: _state),
          FriendsScreen(state: _state),
          StatsScreen(state: _state),
          ProfileScreen(state: _state),
        ][_tab],
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (index) => setState(() => _tab = index),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.place), label: 'Spots'),
            NavigationDestination(icon: Icon(Icons.people), label: 'Friends'),
            NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Stats'),
            NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}
