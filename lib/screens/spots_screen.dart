import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../app_state.dart';
import '../models.dart';

class SpotsScreen extends StatelessWidget {
  const SpotsScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (state.spots.isEmpty) const Text('No spots saved yet.'),
        for (final spot in state.spots)
          Card(
            child: ListTile(
              leading: const Icon(Icons.place),
              title: Text(spot.name),
              subtitle: Text('${spot.radius.round()} m · '
                  '${spot == state.currentSpot ? "You're here" : spot.shared ? 'Shared spot' : 'Only you'}'),
              trailing: Icon(spot.shared ? Icons.people : Icons.lock),
            ),
          ),
        const SizedBox(height: 16),
        FilledButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Save this spot'),
          onPressed: () => showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            builder: (_) => SaveSpotSheet(state: state),
          ),
        ),
      ],
    );
  }
}

class SaveSpotSheet extends StatefulWidget {
  const SaveSpotSheet({super.key, required this.state});

  final AppState state;

  @override
  State<SaveSpotSheet> createState() => _SaveSpotSheetState();
}

class _SaveSpotSheetState extends State<SaveSpotSheet> {
  String _name = '';
  double _radius = 100;
  bool _shared = true;
  bool _loading = true;
  LatLng? _location;

  @override
  void initState() {
    super.initState();
    _loadLocation();
  }

  Future<void> _loadLocation() async {
    try {
      if (widget.state.locationOn) {
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(timeLimit: Duration(seconds: 8)),
        );
        _location = LatLng(position.latitude, position.longitude);
      }
    } catch (_) {
      // No GPS signal: the spot can still be saved without a location.
    }
    if (mounted) setState(() => _loading = false);
  }

  void _save() {
    widget.state.addSpot(Spot(
      name: _name,
      radius: _radius,
      shared: _shared,
      latitude: _location?.latitude,
      longitude: _location?.longitude,
    ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      // Keeps the sheet above the keyboard.
      padding: EdgeInsets.fromLTRB(
          24, 0, 24, 32 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('New study spot', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: _location != null
                ? SpotMap(location: _location!, radius: _radius)
                : Center(
                    child: _loading
                        ? const CircularProgressIndicator()
                        : const Text('Location not available.')),
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Spot name',
              border: OutlineInputBorder(),
            ),
            onChanged: (text) => setState(() => _name = text.trim()),
          ),
          const SizedBox(height: 16),
          Text('Detection radius: ${_radius.round()} m'),
          Slider(
            min: 25,
            max: 500,
            divisions: 19,
            value: _radius,
            onChanged: (value) => setState(() => _radius = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Visible to friends'),
            value: _shared,
            onChanged: (value) => setState(() => _shared = value),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _name.isEmpty || _loading ? null : _save,
            child: const Text('Save spot'),
          ),
        ],
      ),
    );
  }
}

/// Map with the current location and the detection radius around it.
class SpotMap extends StatelessWidget {
  const SpotMap({super.key, required this.location, required this.radius});

  final LatLng location;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      options: MapOptions(
        initialCenter: location,
        initialZoom: 15,
        interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'student_project',
        ),
        CircleLayer(circles: [
          CircleMarker(
            point: location,
            radius: radius,
            useRadiusInMeter: true,
            color: Colors.teal.withValues(alpha: 0.3),
          ),
        ]),
        MarkerLayer(markers: [
          Marker(
            point: location,
            alignment: Alignment.topCenter,
            child: const Icon(Icons.place, color: Colors.red, size: 32),
          ),
        ]),
        SimpleAttributionLayer.singleLink(text: '© OpenStreetMap'),
      ],
    );
  }
}
