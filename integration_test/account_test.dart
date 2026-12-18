import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:habit_tracker_app/app/habit_app.dart';
import 'package:habit_tracker_app/core/api/habit_api.dart';
import 'package:habit_tracker_app/core/state/tracker.dart';
import 'package:habit_tracker_app/core/state/reminders.dart';
import 'package:habit_tracker_app/core/state/device_auth.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Register, check in, restore a session and log in again', (
    t,
  ) async {
    final email = 'mobile${DateTime.now().microsecondsSinceEpoch}@example.test';
    const password = 'Test-pass-123';
    HabitApi testApi() => HabitApi(sessionKey: email);
    final info = await PackageInfo.fromPlatform();
    expect(info.version, isNotEmpty);
    expect(info.buildNumber, isNotEmpty);
    final model = Tracker(api: testApi(), info: info);
    Future<void> waitFor(String label) async {
      for (var i = 0; i < 120 && find.text(label).evaluate().isEmpty; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.text(label), findsWidgets);
      await t.pumpAndSettle();
    }

    Future<void> tap(String label) async {
      // Lazy lists do not build off-screen controls until scrolled.
      for (
        var i = 0;
        i < 4 &&
            find.text(label).evaluate().isEmpty &&
            find.byType(ListView).evaluate().isNotEmpty;
        i++
      ) {
        await t.drag(find.byType(ListView).last, const Offset(0, -300));
        await t.pumpAndSettle();
      }
      final text = find.text(label).last;
      await t.ensureVisible(text);
      await t.pumpAndSettle();
      await t.tap(text);
      await t.pumpAndSettle();
    }

    Future<void> credentials() async {
      await t.enterText(find.byType(TextField).at(0), email);
      await t.enterText(find.byType(TextField).at(1), password);
    }

    await t.pumpWidget(HabitApp(model));
    await waitFor('Register');
    await tap('Register');
    await credentials();
    await t.enterText(find.byType(TextField).at(2), password);
    await tap('Register');
    await waitFor('No habits scheduled');
    expect(model.email, email);
    await tap('Add');
    await t.enterText(find.byType(TextField), 'Practice piano');
    await tap('Add Habit');
    await waitFor('Practice piano');
    await tap('Practice piano');
    await waitFor('1/1');
    await t.longPress(find.text('Practice piano'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), 'Bach');
    await tap('Edit habit');
    await t.enterText(find.byType(TextField).first, 'Play piano');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    await tap('Save changes');
    await waitFor('Play piano');
    expect(model.done, 1);
    await model.preference('unit', 2);
    await model.saveProfile('Pianist', null);
    final restored = Tracker(
      api: testApi(),
      reminders: Reminders(),
      deviceAuth: DeviceAuth(),
    );
    expect(await restored.api!.restore(), isTrue);
    await restored.reload();
    expect(restored.reminderStatus, isNot(ReminderStatus.failed));
    expect(restored.done, 1);
    expect(restored.best, 1);
    expect(restored.unit, 2);
    expect(restored.displayName, 'Pianist');
    expect(restored.habits.single.note, 'Bach');
    await restored.preference('notifications', false);
    expect(restored.reminderStatus, ReminderStatus.off);
    await restored.saveProfile('New display name', null);
    await model.refreshFromServer();
    expect(model.displayName, 'New display name');
    expect(model.flags['notifications'], isFalse);
    await tap('Profile');
    await tap('Log out');
    await waitFor('Login');
    expect(await testApi().restore(), isFalse);
    await credentials();
    await tap('Login');
    await waitFor('1/1');
    expect(model.habits.single.note, 'Bach');
    await tap('Play piano');
    await waitFor('0/1');
    await t.longPress(find.text('Play piano'));
    await t.pumpAndSettle();
    await tap('Delete');
    await tap('Delete');
    await waitFor('No habits scheduled');
    await tap('Profile');
    await tap('Privacy & Security');
    await tap('Delete account');
    await tap('Delete account');
    await waitFor('Login');
    expect(await testApi().restore(), isFalse);
  });
}
