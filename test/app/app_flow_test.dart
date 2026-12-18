import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:habit_tracker_app/core/localization/translations.dart';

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
  test('Translations have every language and preserve all placeholders', () {
    final slots = RegExp(r'\{\w+\}');
    Set<String> keys(String s) => slots.allMatches(s).map((m) => m[0]!).toSet();
    for (final entry in translations.entries) {
      expect(entry.value, hasLength(languageCodes.length - 1));
      for (final value in entry.value) {
        expect(value, isNotEmpty);
        expect(keys(value), keys(entry.key), reason: entry.key);
      }
    }
  });

  for (var i = 1; i < languageCodes.length; i++) {
    testWidgets('Small screen and installed build in ${languageCodes[i]}', (
      t,
    ) async {
      final info = PackageInfo(
        appName: 'Habit+',
        packageName: 'example.test',
        version: '3.2.1',
        buildNumber: '42',
      );
      final m = Tracker(info: info)..language = i;
      String tr(String key) => translate(i, key);
      await start(t, m, const Size(320, 568));
      expect(find.text('Login'), findsNothing);
      await tap(t, tr('Login'));
      final original = m.habits.first;
      await t.longPress(find.text('Morning\nrun'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField), 'Keep my note');
      await tap(t, tr('Done'));
      expect(original.name, 'Morning run');
      expect(original.note, 'Keep my note');
      await tap(t, tr('Status'));
      expect(find.text(tr('Weekly completion')), findsOneWidget);
      await tap(t, tr('Add'));
      await tap(t, tr('Custom'));
      await tap(t, tr('Profile'));
      await t.drag(find.byType(ListView).last, const Offset(0, -650));
      await t.pumpAndSettle();
      expect(find.text('Habit+'), findsOneWidget);
      expect(
        find.text(
          translate(i, 'Version {version} (Build {build})', {
            'version': '3.2.1',
            'build': '42',
          }),
        ),
        findsOneWidget,
      );
      await tap(t, tr('Privacy & Security'));
      expect(
        find.text(tr('Cover Habit+ when you leave the app')),
        findsOneWidget,
      );
      await t.pumpWidget(const SizedBox());
    });
  }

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
      expect(find.text('habit-plus-export.json'), findsOneWidget);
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
      expect(find.text('ភាសាកម្មវិធី'), findsOneWidget);
      await t.tap(find.byIcon(Icons.chevron_left));
      await t.pumpAndSettle();
      expect(find.text('ការកំណត់'), findsOneWidget);
      expect(find.text('ប្រវត្តិរូប'), findsOneWidget);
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
