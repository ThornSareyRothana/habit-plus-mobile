import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:habit_tracker_app/core/localization/translations.dart';
import 'package:habit_tracker_app/core/models/habit.dart';
import 'package:habit_tracker_app/core/utils/dates.dart';

typedef Reminder = ({String body, tz.TZDateTime next, bool daily, bool repeat});

List<Reminder> planReminders(
  List<Habit> habits,
  tz.TZDateTime now, {
  required bool quiet,
  required bool private,
  int language = 0,
}) {
  final plan = <Reminder>[];
  for (final habit in habits) {
    final hour = habit.reminder ~/ 60, minute = habit.reminder % 60;
    if (quiet && (hour >= 22 || hour < 7)) continue;
    final body = private
        ? translate(language, 'Time for your habit.')
        : translate(language, 'Time for {habit}', {'habit': habit.name});
    final skipToday =
        habit.dates.contains(day(now)) &&
        habit.reminder > now.hour * 60 + now.minute;
    final daily = habit.days.length == 7 && !skipToday;
    for (final weekday in daily ? [0] : habit.days) {
      var offset = daily ? 0 : (weekday - now.weekday) % 7;
      tz.TZDateTime occurrence() => tz.TZDateTime(
        now.location,
        now.year,
        now.month,
        now.day + offset,
        hour,
        minute,
      );
      if (!occurrence().isAfter(now)) offset += daily ? 1 : 7;
      // Native calendar repeats ignore the start date. Keep other weekdays
      // recurring and bridge the skipped weekday until the next sync.
      if (skipToday && offset == 0) {
        for (offset = 7; offset <= 8 * 7; offset += 7) {
          plan.add((
            next: occurrence(),
            daily: false,
            repeat: false,
            body: body,
          ));
        }
      } else {
        plan.add((next: occurrence(), daily: daily, repeat: true, body: body));
      }
    }
  }
  return plan..sort((a, b) => a.next.compareTo(b.next));
}

enum ReminderStatus {
  ready,
  off,
  blocked,
  approximate,
  limited,
  failed;

  String? get message => switch (this) {
    ready => null,
    off => 'Daily notifications are off.',
    blocked =>
      'Allow notifications for Habit+ in device settings to receive reminders.',
    approximate =>
      'Android may delay reminders. Allow precise alarms for on-time alerts.',
    limited =>
      'Device limit reached. Only the earliest reminder schedules are active.',
    failed => 'Could not schedule reminders. Try again in Profile.',
  };
}

class Reminders {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Future<void> _init() async {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_habit_flame'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _initialized = true;
  }

  Future<bool> _allowed(bool request) async {
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      if (request) await ios.requestPermissions(alert: true, sound: true);
      final permissions = await ios.checkPermissions();
      return permissions != null &&
          (permissions.isEnabled || permissions.isProvisionalEnabled);
    }
    if (request) await _android?.requestNotificationsPermission();
    return await _android?.areNotificationsEnabled() ?? false;
  }

  Future<ReminderStatus> sync(
    List<Habit> habits, {
    required bool enabled,
    required bool quiet,
    required bool private,
    bool request = false,
    bool precise = false,
    int language = 0,
  }) async {
    await _init();
    if (!enabled) {
      await _plugin.cancelAll();
      return ReminderStatus.off;
    }
    if (habits.isEmpty && !request) {
      await _plugin.cancelAll();
      return ReminderStatus.ready;
    }
    if (!await _allowed(request)) {
      await _plugin.cancelAll();
      return ReminderStatus.blocked;
    }
    if (precise) await _android?.requestExactAlarmsPermission();
    final exact = await _android?.canScheduleExactNotifications() ?? true;
    final zone = tz.getLocation(
      (await FlutterTimezone.getLocalTimezone()).identifier,
    );
    final plan = planReminders(
      habits,
      tz.TZDateTime.now(zone),
      quiet: quiet,
      private: private,
      language: language,
    );
    final limit = Platform.isIOS ? 64 : 450;
    // This app only owns habit reminders. Replacing them removes deleted
    // habits, obsolete weekdays and previous account details.
    await _plugin.cancelAll();
    var id = 0;
    for (final reminder in plan.take(limit)) {
      await _plugin.zonedSchedule(
        id: ++id,
        title: 'Habit+',
        body: reminder.body,
        scheduledDate: reminder.next,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'habit_reminders',
            translate(language, 'Habit reminders'),
            importance: Importance.high,
            priority: Priority.high,
            category: AndroidNotificationCategory.reminder,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
            presentBanner: true,
          ),
        ),
        matchDateTimeComponents: !reminder.repeat
            ? null
            : reminder.daily
            ? DateTimeComponents.time
            : DateTimeComponents.dayOfWeekAndTime,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
    if (plan.length > limit) return ReminderStatus.limited;
    return exact ? ReminderStatus.ready : ReminderStatus.approximate;
  }
}
