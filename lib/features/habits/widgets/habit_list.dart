import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/models/habit.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';
import 'package:habit_tracker_app/core/utils/dates.dart';
import 'package:habit_tracker_app/core/widgets/panel.dart';
import 'package:habit_tracker_app/features/habits/habit_icons.dart';
import 'package:habit_tracker_app/features/habits/widgets/habit_dialog.dart';

class HabitList extends StatelessWidget {
  const HabitList(this.habits, {super.key, this.shrink = false});
  final List<Habit> habits;
  final bool shrink;
  @override
  Widget build(BuildContext context) {
    final s = context.scale, m = context.model;
    if (habits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(context.tr('No habits scheduled')),
        ),
      );
    }
    return ListView.separated(
      key: ValueKey(habits.length),
      shrinkWrap: shrink,
      physics: shrink ? const NeverScrollableScrollPhysics() : null,
      padding: EdgeInsets.fromLTRB(22 * s, 6 * s, 22 * s, 18 * s),
      itemCount: habits.length,
      separatorBuilder: (_, _) => SizedBox(height: 24 * s),
      itemBuilder: (_, i) {
        final h = habits[i], checked = h.dates.contains(m.today);
        final title = switch (h.name) {
          'Morning run' => 'Morning\nrun',
          'Read 20 pages' => 'Read 20\npages',
          'Drink water' => 'Drink\nwater',
          'Sleep 11pm' => 'Sleep\n11pm',
          _ => h.name,
        };
        return Semantics(
          checked: checked,
          child: GestureDetector(
            onTap: () => context.saveChange(() => m.toggle(h)),
            onLongPress: () => showHabit(context, h),
            child: Panel(
              radius: 20,
              child: Container(
                constraints: BoxConstraints(minHeight: 87 * s),
                padding: EdgeInsets.fromLTRB(30 * s, 10 * s, 25 * s, 10 * s),
                child: Row(
                  children: [
                    Container(
                      height: 44 * s,
                      width: 44 * s,
                      decoration: BoxDecoration(
                        color: Color(h.color),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: h.icon == null ? null : Icon(habitIcons[h.icon!]),
                    ),
                    SizedBox(width: 21 * s),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: font(
                              23 * s,
                              serif: true,
                            ).copyWith(height: .94),
                          ),
                          SizedBox(height: 7 * s),
                          Row(
                            children: [
                              for (int k = -6; k <= 0; k++)
                                Container(
                                  width: 6 * s,
                                  height: 12 * s,
                                  margin: const EdgeInsets.only(right: 1),
                                  decoration: BoxDecoration(
                                    color: h.dates.contains(day(m.today, k))
                                        ? Color.lerp(
                                            Colors.green,
                                            const Color(0xff008000),
                                            (k + 6) / 6,
                                          )
                                        : const Color(0xffc3c9c5),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${h.streak(m.today)}',
                      style: font(24 * s, serif: true),
                    ),
                    SizedBox(width: 18 * s),
                    if (!h.due(m.today))
                      const Icon(Icons.event_outlined, color: Colors.grey)
                    else
                      Container(
                        width: 35 * s,
                        height: 35 * s,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: checked ? ink : Colors.grey,
                            width: 2,
                          ),
                          color: checked ? ink : null,
                        ),
                        child: checked
                            ? Icon(
                                Icons.check,
                                size: 22 * s,
                                color: Colors.white,
                              )
                            : null,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
