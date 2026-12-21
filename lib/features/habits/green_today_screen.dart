import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';
import 'package:habit_tracker_app/core/widgets/avatar.dart';
import 'package:habit_tracker_app/core/widgets/panel.dart';
import 'package:habit_tracker_app/features/habits/habit_icons.dart';
import 'package:habit_tracker_app/features/habits/time_greeting.dart';
import 'package:habit_tracker_app/features/habits/widgets/habit_dialog.dart';

class GreenTodayScreen extends StatelessWidget {
  const GreenTodayScreen(this.profile, {super.key});
  final VoidCallback profile;
  @override
  Widget build(BuildContext context) {
    final m = context.model;
    final ratio = m.scheduled.isEmpty ? 0.0 : m.done / m.scheduled.length;
    final now = m.today;
    return ListView(
      padding: const EdgeInsets.fromLTRB(23, 18, 23, 24),
      children: [
        GestureDetector(
          onTap: profile,
          child: Row(
            children: [
              Avatar(46, photo: m.avatar),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TimeGreeting(
                      style: font(12, color: Colors.black54),
                    ),
                    Text(
                      m.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: font(22, weight: bold),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.local_fire_department_outlined,
                color: Colors.deepOrangeAccent,
              ),
              Text(
                context.tr('{count} days', {'count': m.best}),
                style: font(15, color: Colors.deepOrange),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Panel(
          color: mint,
          radius: 24,
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('Today’s Progress'),
                      style: font(20, color: Colors.white, weight: bold),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      context.tr(
                        'You’re well on your way. Complete your habits to keep the streak going!',
                      ),
                      style: font(13, color: Colors.white),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      context.tr('{done} of {total} habits done', {
                        'done': m.done,
                        'total': m.scheduled.length,
                      }),
                      style: font(13, color: Colors.white, weight: bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.square(
                    dimension: 80,
                    child: CircularProgressIndicator(
                      value: ratio,
                      color: Colors.white,
                      strokeWidth: 7,
                      backgroundColor: Colors.white24,
                    ),
                  ),
                  Text(
                    '${(ratio * 100).round()}%',
                    style: font(18, color: Colors.white, weight: bold),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('Today’s Routine'),
                style: font(21, weight: bold),
              ),
            ),
            Text(MaterialLocalizations.of(context).formatShortMonthDay(now)),
          ],
        ),
        const SizedBox(height: 16),
        for (final (i, h) in m.scheduled.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Panel(
              border: true,
              radius: 20,
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                leading: CircleAvatar(
                  backgroundColor: const Color(0xffecf3f0),
                  child: Icon(
                    h.icon == null
                        ? [
                            Icons.spa_outlined,
                            Icons.local_drink_outlined,
                            Icons.monitor_heart_outlined,
                            Icons.book_outlined,
                            Icons.edit_outlined,
                          ][i % 5]
                        : habitIcons[h.icon!],
                    color: mint,
                  ),
                ),
                title: Text(
                  h.name,
                  style: font(16, weight: strong).copyWith(
                    decoration: h.dates.contains(now)
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                subtitle: Text(
                  context.tr(h.days.length == 7 ? 'Daily' : 'Custom'),
                ),
                trailing: Icon(
                  h.dates.contains(now)
                      ? Icons.check_circle
                      : Icons.circle_outlined,
                  color: mint,
                ),
                onTap: () => m.toggle(h),
                onLongPress: () => showHabit(context, h),
              ),
            ),
          ),
      ],
    );
  }
}
