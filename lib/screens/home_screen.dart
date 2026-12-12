import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import 'focus_session_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final studying = state.friends.where((f) => f.spot != null);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.place),
            title: Text(state.currentSpot?.name ?? 'No spot nearby'),
            subtitle: const Text('Your location'),
          ),
        ),
        const SizedBox(height: 40),
        Center(
          child: FilledButton(
            style: FilledButton.styleFrom(
              shape: const CircleBorder(),
              fixedSize: const Size.square(200),
              textStyle: textTheme.titleLarge,
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => FocusSessionScreen(state: state)),
            ),
            child: const Text('Start focus'),
          ),
        ),
        const SizedBox(height: 40),
        Card(
          child: ListTile(
            leading: const Icon(Icons.timer),
            title: Text('${formatMinutes(sumMinutes(state.weekSessions))} · '
                '${formatPickups(sumPickups(state.weekSessions))}'),
            subtitle: const Text('This week'),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.people),
            title: Text(studying.isEmpty
                ? 'Nobody'
                : studying.map((f) => f.name).join(', ')),
            subtitle: const Text('Studying right now'),
          ),
        ),
      ],
    );
  }
}
