import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';
import 'package:habit_tracker_app/core/widgets/panel.dart';
import 'package:habit_tracker_app/features/analytics/widgets/weekly_chart.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = context.model, s = context.scale;
    final title = font(28 * s, weight: bold, serif: true);
    const colors = [
      0xffe4c69e,
      0xffbfb8f7,
      0xffbedbba,
      0xffbde4fc,
      0xfff8bbf1,
      0xffccc7c0,
    ];
    const bars = [
      0xfff6ac29,
      0xffab71bd,
      0xff8bb57b,
      0xff4844df,
      0xffdd3944,
      0xff7c77d6,
    ];
    return ListView(
      padding: EdgeInsets.fromLTRB(36 * s, 17 * s, 36 * s, 22),
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 10),
          child: Text(
            context.tr('Analytics'),
            style: font(34 * s, serif: true, weight: bold),
          ),
        ),
        SizedBox(height: 17 * s),
        Panel(
          radius: 36,
          padding: EdgeInsets.all(20 * s),
          child: Column(
            children: [
              FittedBox(
                child: Text(context.tr('Weekly completion'), style: title),
              ),
              SizedBox(height: 18 * s),
              WeeklyChart(),
            ],
          ),
        ),
        SizedBox(height: 30 * s),
        Panel(
          radius: 36,
          padding: EdgeInsets.all(26 * s),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('Streaks'), style: title),
              SizedBox(height: 26 * s),
              for (final (i, h) in m.habits.indexed)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 12 * s),
                  child: Row(
                    children: [
                      Container(
                        width: 42 * s,
                        height: 39 * s,
                        decoration: BoxDecoration(
                          color: Color(colors[i % 6]),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      SizedBox(width: 20 * s),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              h.name,
                              style: font(17 * s, weight: bold, serif: true),
                            ),
                            const SizedBox(height: 5),
                            LinearProgressIndicator(
                              value: (h.streak(m.today) / 36).clamp(0, 1),
                              minHeight: 5,
                              borderRadius: BorderRadius.circular(6),
                              color: Color(bars[i % 6]),
                              backgroundColor: line,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 36 * s),
                      SizedBox(
                        width: 34,
                        child: Text(
                          '${h.streak(m.today)}',
                          textAlign: TextAlign.center,
                          style: font(
                            17 * s,
                            weight: bold,
                            serif: true,
                            color: Colors.orange,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
