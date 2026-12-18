import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:habit_tracker_app/app/habit_app.dart';
import 'package:habit_tracker_app/core/state/tracker.dart';

Future<void> start(WidgetTester t, Tracker m, Size size) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(HabitApp(m));
  await t.pumpAndSettle();
}

Future<void> tap(WidgetTester t, String label) async {
  final f = find.text(label).last;
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'Splash, register, daily progress, add, status and settings flow',
    (t) async {
      final m = Tracker();
      await start(t, m, const Size(440, 956));
      await tap(t, 'Register');
      expect(find.byType(TextField), findsNWidgets(3));
      await tap(t, 'Register');
      expect(find.text('4/6'), findsOneWidget);
      await tap(t, 'Meditate');
      expect(find.text('3/6'), findsOneWidget);
      await tap(t, 'See all');
      expect(find.text('No phone'), findsOneWidget);
      await t.tap(find.byIcon(Icons.chevron_left));
      await t.pumpAndSettle();
      await tap(t, 'Add');
      await t.enterText(find.byType(TextField), 'Practice piano');
      await tap(t, 'Add Habit');

      expect(find.text('Practice piano'), findsOneWidget);
      await t.longPress(find.text('Practice piano'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'Warm up first');
      await tap(t, 'Done');
      expect(m.habits.first.note, 'Warm up first');
      await tap(t, 'Status');
      expect(find.text('Weekly completion'), findsOneWidget);
      await tap(t, 'Profile');
      await tap(t, 'Water Intake Units');
      await tap(t, 'Cups');
      expect(m.unit, 2);
      await tap(t, 'Export My Data');
      await tap(t, 'JSON');
      await t.drag(find.text('DATE RANGE'), const Offset(0, -400));
      await t.pumpAndSettle();
      await tap(t, 'Export data');
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(find.text('habitual-export.json'), findsOneWidget);
      await tap(t, 'Done');
      await tap(t, 'Privacy & Security');
      await tap(t, 'Delete account');
      await tap(t, 'Cancel');
      expect(m.habits.length, 7);
      await t.tap(find.byIcon(Icons.chevron_left));
      await t.pumpAndSettle();
      await tap(t, 'Languages');
      await tap(t, 'Khmer');
      expect(m.language, 1);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets('Cancel export and confirm local reset', (t) async {
    final m = Tracker();
    await start(t, m, const Size(440, 956));
    await tap(t, 'Login');
    await tap(t, 'Profile');
    await tap(t, 'Privacy & Security');
    await tap(t, 'Delete account');
    await tap(t, 'Export data first');
    await t.ensureVisible(find.text('Export data'));
    await t.tap(find.text('Export data'));
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(find.text('FORMAT'), findsOneWidget);
    await t.tap(find.byIcon(Icons.chevron_left));
    await t.pumpAndSettle();
    await tap(t, 'Delete account');
    await tap(t, 'Delete account');
    expect(m.habits, isEmpty);
    expect(find.text('Register'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
  });
  for (final green in [false, true]) {
    testWidgets('Small device layout green=$green', (t) async {
      await start(t, Tracker(green: green), const Size(320, 568));
      if (!green) await tap(t, 'Login');
      await tap(t, green ? 'Trends' : 'Status');
      if (green) {
        await t.tap(find.byIcon(Icons.add));
        await t.pumpAndSettle();
      } else {
        await tap(t, 'Add');
      }
      await tap(t, 'Custom');
      await tap(t, green ? 'Settings' : 'Profile');
      await tap(t, 'Export My Data');
      await t.drag(find.text('DATE RANGE'), const Offset(0, -400));
      await t.pumpAndSettle();
      await tap(t, 'Export data');
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(find.text('Your export is ready'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  }
}
