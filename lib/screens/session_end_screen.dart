import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';

/// Summary after a session, which can be saved or discarded.
class SessionEndScreen extends StatelessWidget {
  const SessionEndScreen({super.key, required this.state, required this.session});

  final AppState state;
  final FocusSession session;

  @override
  Widget build(BuildContext context) {
    final start = TimeOfDay.fromDateTime(session.start).format(context);
    final end = TimeOfDay.fromDateTime(session.end).format(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Session complete'),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.timer),
                  title: Text(formatMinutes(session.duration.inMinutes)),
                  subtitle: Text('$start – $end'),
                ),
                ListTile(
                  leading: const Icon(Icons.back_hand),
                  title: Text(formatPickups(session.pickups)),
                ),
                ListTile(
                  leading: const Icon(Icons.place),
                  title: Text(session.spotName),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () {
              state.addSession(session);
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
  }
}
