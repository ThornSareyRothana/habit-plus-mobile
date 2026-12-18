import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:local_auth/local_auth.dart';

import 'package:habit_tracker_app/core/api/habit_api.dart';
import 'package:habit_tracker_app/core/models/habit.dart';
import 'package:habit_tracker_app/core/state/device_auth.dart';
import 'package:habit_tracker_app/core/state/reminders.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Native device protection reports a missing passcode safely', (
    t,
  ) async {
    if (!await LocalAuthentication().isDeviceSupported()) {
      await expectLater(
        DeviceAuth().verify('Enable App Lock'),
        throwsA(isA<ApiError>()),
      );
    }
  });

  // Use a fresh, disposable iOS simulator with provisional (quiet) delivery.
  testWidgets(
    'iOS registers, replaces and cancels recurring habit alerts',
    (t) async {
      final service = Reminders();
      final plugin = FlutterLocalNotificationsPlugin();
      Future<ReminderStatus> sync(List<Habit> habits, {bool private = false}) =>
          service.sync(habits, enabled: true, quiet: false, private: private);
      await sync([]);
      addTearDown(plugin.cancelAll);
      final ios = plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()!;
      expect(
        await ios.requestPermissions(
          provisional: true,
          alert: true,
          sound: true,
        ),
        isTrue,
      );
      final now = DateTime.now();
      expect(
        await sync([Habit('Read', 0, created: now)]),
        ReminderStatus.ready,
      );
      expect(
        (await plugin.pendingNotificationRequests()).single.body,
        contains('Read'),
      );
      expect(
        await sync([
          Habit('Write', 0, created: now, days: [1, 3, 5]),
        ], private: true),
        ReminderStatus.ready,
      );
      final requests = await plugin.pendingNotificationRequests();
      expect(requests, hasLength(3));
      expect(requests.every((r) => r.body == 'Time for your habit.'), isTrue);
      await sync([]);
      expect(await plugin.pendingNotificationRequests(), isEmpty);
    },
    skip: !Platform.isIOS,
  );
}
