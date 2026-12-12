import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';

enum Period { day, week, month }

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  Period _period = Period.week;
  int _offset = 0; // 0 = current period, -1 = previous one, ...

  DateTime _periodStart(int offset) {
    final now = DateTime.now();
    return switch (_period) {
      Period.day => DateTime(now.year, now.month, now.day + offset),
      Period.week =>
        DateTime(now.year, now.month, now.day - now.weekday + 1 + 7 * offset),
      Period.month => DateTime(now.year, now.month + offset),
    };
  }

  @override
  Widget build(BuildContext context) {
    final start = _periodStart(_offset);
    final end = _periodStart(_offset + 1);
    final lastDay = DateTime(end.year, end.month, end.day - 1);
    final sessions = widget.state.sessions
        .where((s) => !s.start.isBefore(start) && s.start.isBefore(end))
        .toList();

    final minutes = sumMinutes(sessions);
    final pickups = sumPickups(sessions);
    final pickupsPerHour = minutes == 0 ? 0.0 : pickups / (minutes / 60);

    final dates = MaterialLocalizations.of(context);
    final title = switch (_period) {
      Period.day => dates.formatMediumDate(start),
      Period.week =>
        '${dates.formatShortMonthDay(start)} – ${dates.formatShortMonthDay(lastDay)}',
      Period.month => dates.formatMonthYear(start),
    };

    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const times = [
      'Night (0–6 h)',
      'Morning (6–12 h)',
      'Afternoon (12–18 h)',
      'Evening (18–24 h)',
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton(
          segments: const [
            ButtonSegment(value: Period.day, label: Text('Day')),
            ButtonSegment(value: Period.week, label: Text('Week')),
            ButtonSegment(value: Period.month, label: Text('Month')),
          ],
          selected: {_period},
          onSelectionChanged: (selection) => setState(() {
            _period = selection.first;
            _offset = 0;
          }),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () => setState(() => _offset--),
            ),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: _offset == 0 ? null : () => setState(() => _offset++),
            ),
          ],
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.timer),
            title: Text(formatMinutes(minutes)),
            subtitle: Text('${formatPickups(pickups)} · '
                '${pickupsPerHour.toStringAsFixed(1)} per hour'),
          ),
        ),
        if (sessions.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Text('No sessions in this period.', textAlign: TextAlign.center),
          )
        else ...[
          if (_period == Period.week)
            StatsSection('By day', {
              for (var i = 0; i < 7; i++)
                weekdays[i]: sessions.where((s) => s.start.weekday == i + 1),
            }),
          if (_period == Period.month)
            StatsSection('By week', {
              for (var day = 1; day <= lastDay.day; day += 7)
                'From ${dates.formatShortMonthDay(DateTime(start.year, start.month, day))}':
                    sessions.where((s) => (s.start.day - 1) ~/ 7 == day ~/ 7),
            }),
          StatsSection('By location', {
            for (final spot in sessions.map((s) => s.spotName).toSet())
              spot: sessions.where((s) => s.spotName == spot),
          }),
          StatsSection('By time of day', {
            for (var i = 0; i < 4; i++)
              times[i]: sessions.where((s) => s.start.hour ~/ 6 == i),
          }),
        ],
      ],
    );
  }
}

/// Title with one bar per group, e.g. one bar per location.
class StatsSection extends StatelessWidget {
  const StatsSection(this.title, this.groups, {super.key});

  final String title;
  final Map<String, Iterable<FocusSession>> groups;

  @override
  Widget build(BuildContext context) {
    final total = sumMinutes(groups.values.expand((sessions) => sessions));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        for (final group in groups.entries) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text(group.key)),
              Text('${formatMinutes(sumMinutes(group.value))} · '
                  '${formatPickups(sumPickups(group.value))}'),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: total == 0 ? 0 : sumMinutes(group.value) / total,
            minHeight: 8,
          ),
        ],
      ],
    );
  }
}
