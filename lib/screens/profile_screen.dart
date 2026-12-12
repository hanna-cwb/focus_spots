import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app_state.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.state});

  final AppState state;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final _name = TextEditingController(text: widget.state.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _changePhoto() async {
    final image = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 300, maxHeight: 300);
    if (image == null) return; // cancelled
    widget.state.photo = await image.readAsBytes();
    await widget.state.saveSettings();
  }

  void _saveName() {
    widget.state.name = _name.text.trim();
    widget.state.saveSettings();
    FocusScope.of(context).unfocus(); // closes the keyboard
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Name saved.')));
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: CircleAvatar(
            radius: 50,
            foregroundImage:
                state.photo == null ? null : MemoryImage(state.photo!),
            child: const Icon(Icons.person, size: 50),
          ),
        ),
        TextButton(onPressed: _changePhoto, child: const Text('Change photo')),
        const SizedBox(height: 8),
        TextField(
          controller: _name,
          maxLength: 20,
          decoration: const InputDecoration(
            labelText: 'Your name',
            border: OutlineInputBorder(),
          ),
        ),
        FilledButton(onPressed: _saveName, child: const Text('Save name')),
        const SizedBox(height: 24),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Cloud backup'),
          subtitle: Text(state.cloudConnected
              ? 'Spots and sessions are saved'
              : 'Not connected'),
          trailing: Icon(state.cloudConnected ? Icons.cloud_done : Icons.cloud_off),
        ),
        Text('Settings', style: Theme.of(context).textTheme.titleLarge),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Use my location'),
          subtitle: const Text('Change it in the iPhone settings'),
          value: state.locationOn,
          onChanged: (_) => state.changeLocationAccess(),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Vibrate on pickup'),
          value: state.vibrate,
          onChanged: (value) {
            state.vibrate = value;
            state.saveSettings();
          },
        ),
      ],
    );
  }
}
