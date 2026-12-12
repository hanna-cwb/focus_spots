import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../models.dart';

class FriendsScreen extends StatelessWidget {
  const FriendsScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final ranking = state.ranking;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final friend in state.friends)
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor:  Color.fromARGB(255, 1, 97, 88),
                foregroundColor: Colors.white,
                child: Text(friend.name[0]),
              ),
              title: Text(friend.name),
              subtitle: Text(friend.spot == null
                  ? 'Offline'
                  : 'At ${friend.spot} for ${friend.minutes} min'),
            ),
          ),
        const SizedBox(height: 8),
        FilledButton.icon(
          icon: const Icon(Icons.person_add),
          label: const Text('Add friend'),
          onPressed: () => showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            builder: (_) => AddFriendSheet(friendCode: state.friendCode),
          ),
        ),
        const SizedBox(height: 24),
        Text('Ranking this week', style: textTheme.titleLarge),
        const SizedBox(height: 8),
        Card.outlined(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < ranking.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                ListTile(
                  leading: Text('${i + 1}.', style: textTheme.titleLarge),
                  title: Text(ranking[i].key),
                  trailing: Text(formatMinutes(ranking[i].value),
                      style: textTheme.titleMedium),
                  tileColor: ranking[i].key == 'You' ? Colors.teal.shade100 : null,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class AddFriendSheet extends StatefulWidget {
  const AddFriendSheet({super.key, required this.friendCode});

  final String friendCode;

  @override
  State<AddFriendSheet> createState() => _AddFriendSheetState();
}

class _AddFriendSheetState extends State<AddFriendSheet> {
  String _code = '';

  void _send() {
    // TODO: send the request via Firestore.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Friend request sent to code $_code.')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Keeps the sheet above the keyboard.
      padding: EdgeInsets.fromLTRB(
          24, 0, 24, 32 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Add friend', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: '6-digit friend code',
              border: OutlineInputBorder(),
            ),
            onChanged: (text) => setState(() => _code = text),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _code.length == 6 ? _send : null,
            child: const Text('Send request'),
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(widget.friendCode),
            subtitle: const Text('Your friend code'),
            trailing: IconButton(
              icon: const Icon(Icons.copy),
              onPressed: () =>
                  Clipboard.setData(ClipboardData(text: widget.friendCode)),
            ),
          ),
        ],
      ),
    );
  }
}
