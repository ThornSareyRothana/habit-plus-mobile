import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:habit_tracker_app/core/models/habit.dart';
import 'package:habit_tracker_app/core/state/tracker.dart';
import 'package:habit_tracker_app/core/utils/dates.dart';

void main() {
  test('Habit schedules, day changes and local persistence', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final now = DateTime(2026, 12, 18);
    final m = Tracker(prefs: p, now: now);
    expect(m.best, 21);
    m.toggle(m.habits.last);
    expect(m.done, 5);
    final loaded = Tracker(prefs: p, now: now);
    expect(loaded.done, 5);
    expect(Tracker(prefs: p, now: day(now, 1)).done, 0);
    expect(Habit('Rest', 0, created: day(now), days: [7]).due(day(now)), false);
  });
}
