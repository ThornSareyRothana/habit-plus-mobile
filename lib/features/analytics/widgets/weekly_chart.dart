import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';
import 'package:habit_tracker_app/core/utils/dates.dart';

class WeeklyChart extends StatelessWidget {
  const WeeklyChart({super.key});
  @override
  Widget build(BuildContext context) {
    final m = context.model, s = context.scale;
    final green = m.green;
    final heights = List.generate(7, (i) {
      final date = day(m.today, i - 6);
      final due = m.habits.where((h) => h.due(date));
      return due.isEmpty
          ? 0.0
          : due.where((h) => h.dates.contains(date)).length / due.length;
    });
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (int weekday = 1; weekday <= 7; weekday++)
          Expanded(
            child: Builder(
              builder: (_) {
                final fraction = heights[(weekday - m.today.weekday + 6) % 7];
                final label = [
                  'Mon',
                  'Tue',
                  'Wed',
                  'Thu',
                  'Fri',
                  'Sat',
                  'Sun',
                ][weekday - 1];
                final active = weekday == m.today.weekday;
                return Tooltip(
                  message: '${(fraction * 100).round()}%',
                  child: Column(
                    children: [
                      Container(
                        height: (green ? 88 : 134) * s,
                        width: (green ? 10 : 38) * s,
                        alignment: Alignment.bottomCenter,
                        decoration: BoxDecoration(
                          color: green ? const Color(0xffedf1ef) : null,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: FractionallySizedBox(
                          heightFactor: fraction,
                          child: Container(
                            margin: EdgeInsets.symmetric(
                              horizontal: green ? 0 : 2,
                            ),
                            decoration: BoxDecoration(
                              color: green
                                  ? (active
                                        ? mint
                                        : mint.withValues(alpha: .34))
                                  : active
                                  ? const Color(0xff9464de)
                                  : const Color(0xffbba4df),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(9),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        child: Text(
                          green ? label[0] : label,
                          style: font(
                            green ? 12 : 18 * s,
                            color: Colors.grey,
                            serif: !green,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
