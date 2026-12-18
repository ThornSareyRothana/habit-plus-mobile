import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';
import 'package:habit_tracker_app/core/widgets/panel.dart';
import 'package:habit_tracker_app/features/analytics/widgets/weekly_chart.dart';

class GreenTrendsScreen extends StatelessWidget {
  const GreenTrendsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = context.model;
    final count = m.habits.fold(
      0,
      (sum, h) =>
          sum +
          h.dates
              .where((d) => d.month == m.today.month && d.year == m.today.year)
              .length,
    );
    Widget stat(String label, String value, IconData icon) => Expanded(
      child: Panel(
        border: true,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr(label),
                    style: font(11, color: Colors.black54, weight: bold),
                  ),
                ),
                Icon(icon, color: mint),
              ],
            ),
            const SizedBox(height: 10),
            Text(value, style: font(23, weight: bold)),
          ],
        ),
      ),
    );
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('Your Trends'),
                style: font(26, weight: bold),
              ),
            ),
            const Icon(Icons.calendar_today_outlined),
          ],
        ),
        const SizedBox(height: 26),
        Row(
          children: [
            stat(
              'COMPLETION',
              '${m.scheduled.isEmpty ? 0 : (m.done * 100 / m.scheduled.length).round()}%',
              Icons.check_circle_outline,
            ),
            const SizedBox(width: 12),
            stat(
              'BEST STREAK',
              context.tr('{count} days', {'count': m.best}),
              Icons.local_fire_department_outlined,
            ),
          ],
        ),
        const SizedBox(height: 22),
        Panel(
          border: true,
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('This Week’s Activity'),
                style: font(20, weight: bold),
              ),
              const SizedBox(height: 10),
              Text(context.tr('Completion rate for the last 7 days')),
              const SizedBox(height: 28),
              const WeeklyChart(),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Panel(
          border: true,
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('Monthly Overview'),
                style: font(19, weight: bold),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: Text(context.tr('Completed habits'))),
                  Text(context.tr('{count} times', {'count': count})),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: Text(context.tr('Current streak'))),
                  Text(context.tr('{count} days', {'count': m.best})),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
