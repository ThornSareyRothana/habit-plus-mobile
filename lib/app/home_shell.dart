import 'dart:async';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';
import 'package:habit_tracker_app/core/widgets/backdrop.dart';
import 'package:habit_tracker_app/features/analytics/analytics_screen.dart';
import 'package:habit_tracker_app/features/analytics/green_trends_screen.dart';
import 'package:habit_tracker_app/features/habits/green_today_screen.dart';
import 'package:habit_tracker_app/features/habits/new_habit_screen.dart';
import 'package:habit_tracker_app/features/habits/today_screen.dart';
import 'package:habit_tracker_app/features/settings/settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int index = 0;
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => context.model.refresh(),
    );
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  void select(int tab) => setState(() => index = tab);
  @override
  Widget build(BuildContext context) {
    final green = context.model.green;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Backdrop(
        child: Column(
          children: [
            Expanded(
              child: SafeArea(
                bottom: false,
                child: IndexedStack(
                  index: index,
                  children: [
                    if (green)
                      GreenTodayScreen(() => select(3))
                    else
                      TodayScreen(() => select(3)),
                    NewHabitScreen(() => select(0)),
                    if (green)
                      const GreenTrendsScreen()
                    else
                      const AnalyticsScreen(),
                    const SettingsScreen(),
                  ],
                ),
              ),
            ),
            if (MediaQuery.viewInsetsOf(context).bottom == 0)
              _Tabs(index, select),
          ],
        ),
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs(this.index, this.select);
  final int index;
  final ValueChanged<int> select;
  @override
  Widget build(BuildContext context) {
    final green = context.model.green;
    final labels = green
        ? ['Home', 'Add', 'Trends', 'Settings']
        : ['Today', 'Add', 'Status', 'Profile'];
    final icons = green
        ? [
            Icons.home_outlined,
            Icons.add,
            Icons.show_chart,
            Icons.settings_outlined,
          ]
        : [
            CupertinoIcons.square_grid_2x2,
            Icons.add_circle_outline,
            CupertinoIcons.chart_bar,
            CupertinoIcons.person_fill,
          ];
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height > 840 ? 76 : 61,
          child: Row(
            children: [
              for (final i in (green ? [0, 2, 1, 3] : [0, 1, 2, 3]))
                Expanded(
                  child: Semantics(
                    selected: index == i,
                    button: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => select(i),
                      child: Builder(
                        builder: (_) {
                          final color = index == i
                              ? (green ? mint : ink)
                              : green
                              ? Colors.black54
                              : Colors.black;
                          return Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (green && i == 1)
                                const CircleAvatar(
                                  backgroundColor: Color(0xffe3f0ed),
                                  child: Icon(Icons.add, color: mint),
                                )
                              else ...[
                                Icon(
                                  icons[i],
                                  size: green ? 24 : 32,
                                  color: color,
                                ),
                                Text(
                                  context.tr(labels[i]),
                                  style: font(10, color: color),
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
