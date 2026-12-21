import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';
import 'package:habit_tracker_app/core/widgets/avatar.dart';
import 'package:habit_tracker_app/core/widgets/detail.dart';
import 'package:habit_tracker_app/features/habits/time_greeting.dart';
import 'package:habit_tracker_app/features/habits/widgets/habit_list.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen(this.profile, {super.key});
  final VoidCallback profile;
  @override
  Widget build(BuildContext context) {
    final m = context.model, s = context.scale;
    final header = Padding(
      padding: EdgeInsets.fromLTRB(46 * s, 16 * s, 36 * s, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: profile,
            child: Row(
              children: [
                Avatar(54 * s, photo: m.avatar),
                SizedBox(width: 16 * s),
                Expanded(
                  child: Text(
                    m.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: font(25 * s, serif: true),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 15 * s),
          TimeGreeting(
            style: font(24 * s, color: const Color(0xffd2cfea)),
          ),
          FittedBox(
            child: Text(
              context.tr('Today’s habits'),
              style: font(30 * s, weight: bold),
            ),
          ),
          SizedBox(height: 16 * s),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Summary(
                'Done Today',
                '${m.done}/${m.scheduled.length}',
                'Habits',
                true,
              ),
              SizedBox(width: 28 * s),
              _Summary('Best Streak', '${m.best}', 'days', false),
            ],
          ),
          SizedBox(height: 9 * s),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('Habits'),
                  style: font(20 * s, color: ink, weight: strong),
                ),
              ),
              TextButton(
                onPressed: () =>
                    context.open(Detail('Habits', HabitList(m.habits))),
                child: Text(
                  context.tr('See all'),
                  style: font(16 * s, color: ink, weight: strong),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (_, box) {
        if (box.maxHeight < 620 * s ||
            MediaQuery.textScalerOf(context).scale(1) > 1.15) {
          return ListView(
            children: [header, HabitList(m.scheduled, shrink: true)],
          );
        }
        return Column(
          children: [
            header,
            Expanded(child: HabitList(m.scheduled)),
          ],
        );
      },
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.label, this.value, this.unit, this.primary);
  final String label, value, unit;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    final s = context.scale, c = primary ? ink : Colors.black;
    Widget text(String t, double size) => FittedBox(
      child: Text(
        t,
        style: font(size * s, color: c, weight: strong),
      ),
    );
    return Flexible(
      child: Container(
        width: 130 * s,
        height: 130 * s,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(21),
          color: primary ? const Color(0x408478e0) : const Color(0x55dfdfdf),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            text(context.tr(label), 16),
            Flexible(child: text(value, 50)),
            text(context.tr(unit), 16),
          ],
        ),
      ),
    );
  }
}
