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
        if (state.friends.isEmpty) const Text('No friends added yet.'),
        for (final friend in state.friends)
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor:  Color.fromARGB(255, 1, 97, 88),
                foregroundColor: Colors.white,
                child: Text(friend.name.characters.first),
              ),
              title: Text(friend.name),
              subtitle: Text(friend.isStudying
                  ? 'Studying${friend.studyingAt == null ? '' : ' at ${friend.studyingAt}'}'
                      ' for ${friend.studyingMinutes} min'
                  : 'Offline'),
              trailing: IconButton(
                icon: const Icon(Icons.person_remove),
                onPressed: () => state.removeFriend(friend.id),
              ),
            ),
          ),
        for (final request in state.requests)
          Card(
            child: ListTile(
              leading: const Icon(Icons.person_add),
              title: Text(request.name),
              subtitle: const Text('Wants to be your friend'),
              trailing: FilledButton(
                onPressed: () => state.acceptFriend(request.id),
                child: const Text('Accept'),
              ),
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
            builder: (_) => AddFriendSheet(state: state),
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
                  title: Text(ranking[i].name),
                  trailing: Text(formatMinutes(ranking[i].minutes),
                      style: textTheme.titleMedium),
                  tileColor: ranking[i].name == 'You' ? Colors.teal.shade100 : null,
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
  const AddFriendSheet({super.key, required this.state});

  final AppState state;

  @override
  State<AddFriendSheet> createState() => _AddFriendSheetState();
}

class _AddFriendSheetState extends State<AddFriendSheet> {
  String _code = '';

  Future<void> _send() async {
    var message = 'Request sent.';
    try {
      if (!await widget.state.addFriend(_code)) message = 'Code not found.';
    } catch (_) {
      message = 'No connection.';
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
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
            onPressed:
                _code.length == 6 && widget.state.name.isNotEmpty ? _send : null,
            child: Text(widget.state.name.isEmpty
                ? 'Set your name in the profile first'
                : 'Send request'),
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(widget.state.friendCode.isEmpty
                ? 'Not available'
                : widget.state.friendCode),
            subtitle: const Text('Your friend code'),
            trailing: IconButton(
              icon: const Icon(Icons.copy),
              onPressed: () =>
                  Clipboard.setData(ClipboardData(text: widget.state.friendCode)),
            ),
          ),
        ],
      ),
    );
  }
}
