import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:habit_tracker_app/app/lock_gate.dart';
import 'package:habit_tracker_app/app/habit_app.dart';
import 'package:habit_tracker_app/core/api/habit_api.dart';
import 'package:habit_tracker_app/core/models/habit.dart';
import 'package:habit_tracker_app/core/state/device_auth.dart';
import 'package:habit_tracker_app/core/state/reminders.dart';
import 'package:habit_tracker_app/core/state/session.dart';
import 'package:habit_tracker_app/core/state/tracker.dart';

class _Auth implements DeviceAuth {
  bool granted = false;
  int attempts = 0;
  @override
  Future<void> verify(String reason) async {
    attempts++;
    if (!granted) throw const ApiError('Cancelled');
  }
}

class _Api extends HabitApi {
  bool locked = false;
  bool expired = false;
  @override
  Future<void> forget() async {
    forgotten = true;
  }

  bool forgotten = false;
  bool offline = false;
  String name = 'Reader';
  int reads = 0;

  @override
  Future<bool> restore() async => !forgotten;

  @override
  Future<Map<String, dynamic>> request(
    String method,
    String path, [
    Map<String, dynamic>? body,
    bool anonymous = false,
  ]) async {
    if (offline) throw const ApiError('Offline');
    if (expired) throw const ApiError('Expired', expired: true);
    if (path == '/me') {
      if (method == 'GET') reads++;
      locked = body?['settings']?['lock'] ?? locked;
      return {
        'name': name,
        'email': 'reader@example.test',
        'settings': {
          'language': 0,
          'unit': 0,
          'lock': locked,
          'notifications': true,
          'quiet': false,
          'hide': false,
          'analytics': false,
        },
      };
    }
    if (path == '/habits' && method == 'GET') return {'data': []};
    if (method == 'POST' && path == '/habits' || method == 'PATCH') {
      return {
        'data': {...body!, 'id': 1, 'dates': []},
      };
    }
    return {};
  }
}

class _Schedule implements Reminders {
  List<Habit> scheduled = [];
  int syncCount = 0;
  bool blocked = false, hidden = false;
  @override
  Future<ReminderStatus> sync(
    List<Habit> habits, {
    required bool enabled,
    required bool quiet,
    required bool private,
    bool request = false,
    bool precise = false,
    int language = 0,
  }) async {
    syncCount++;
    scheduled = enabled && !blocked ? habits : [];
    hidden = private;
    if (!enabled) return ReminderStatus.off;
    return blocked ? ReminderStatus.blocked : ReminderStatus.ready;
  }
}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test('Early check-ins skip today, but keep future days and undo', () async {
    final now = tz.TZDateTime(tz.getLocation('Asia/Phnom_Penh'), 2026, 1, 5, 7);
    final schedule = _Schedule();
    final m = Tracker(api: _Api(), reminders: schedule, now: now);
    await m.reload();
    await m.saveHabit(Habit('Read', 0, created: m.today));
    final habit = m.habits.single;
    final before = schedule.syncCount;
    await m.toggle(habit);
    expect(schedule.syncCount, before + 1);
    List<Reminder> plan(Habit h) =>
        planReminders([h], now, quiet: false, private: false, language: 3);
    final alerts = plan(habit);
    expect(alerts.first.body, '该做「Read」了');
    expect(alerts.first.next.day, 6);
    expect(alerts.where((r) => r.repeat).length, 6);
    expect(
      alerts
          .where((r) => r.repeat)
          .every((r) => !r.daily && r.next.weekday != now.weekday),
      isTrue,
    );
    final weekly = plan(
      Habit('Read', 0, created: m.today, days: [1, 3], dates: habit.dates),
    );
    expect(weekly.first.next.day, 7);
    expect(weekly[1].next.day, 12);
    expect(weekly[1].repeat, isFalse);
    await m.toggle(habit);
    expect(schedule.syncCount, before + 2);
    expect(plan(habit).single.daily, isTrue);
    expect(plan(habit).single.next.day, 5);
  });

  testWidgets('Locked offline sign-out clears saved login and private routes', (
    t,
  ) async {
    final api = _Api()..locked = true;
    final schedule = _Schedule();
    final m = Tracker(api: api, reminders: schedule, deviceAuth: _Auth());
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpWidget(HabitApp(m));
    await t.pumpAndSettle();
    expect(find.text('Cancelled'), findsOneWidget);
    await m.saveHabit(Habit('Private', 0, created: m.today));
    api.offline = true;
    await t.tap(find.text('Log out'));
    await t.pumpAndSettle();
    expect(api.forgotten, isTrue);
    expect(schedule.scheduled, isEmpty);
    expect(m.email, isNull);
    expect(m.habits, isEmpty);
    expect(find.text('Login'), findsWidgets);
    expect(Navigator.of(t.element(find.text('Login').first)).canPop(), isFalse);
  });

  testWidgets(
    'Resume reloads remote changes, keeps offline data and exits on expiry',
    (t) async {
      final api = _Api();
      final m = Tracker(api: api);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpWidget(HabitApp(m));
      await t.pumpAndSettle();
      Future<void> resume() async {
        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          t.binding.handleAppLifecycleStateChanged(state);
          await t.pump();
        }
        await t.pumpAndSettle();
      }

      expect(m.displayName, 'Reader');
      api.name = 'Changed';
      await resume();
      expect(m.displayName, 'Changed');
      expect(api.reads, 2);
      api.offline = true;
      await resume();
      expect(m.displayName, 'Changed');
      api.offline = false;
      api.expired = true;
      await resume();
      expect(m.email, isNull);
      expect(find.text('Login'), findsWidgets);
    },
  );

  test(
    'Schedule edits preserve previous weekdays, misses and old check-ins',
    () {
      final habit = Habit.fromJson({
        'name': 'Read',
        'color': 0,
        'created': '2026-01-05',
        'category': 'Learning',
        'days': [1, 2, 3, 4, 5, 6, 7],
        'reminder': 480,
        'dates': ['2026-01-05', '2026-01-07', '2026-01-09', '2026-01-11'],
        'schedule_history': [
          {
            'until': '2026-01-09',
            'days': [1, 3, 5],
          },
          {
            'until': '2026-01-12',
            'days': [7],
          },
        ],
      });
      expect(habit.due(DateTime.utc(2026, 1, 6)), isFalse);
      expect(habit.due(DateTime.utc(2026, 1, 9)), isTrue);
      expect(habit.due(DateTime.utc(2026, 1, 10)), isFalse);
      expect(habit.streak(DateTime.utc(2026, 1, 12)), 4);
      habit.dates.remove(DateTime.utc(2026, 1, 11));
      expect(habit.streak(DateTime.utc(2026, 1, 12)), 0);
    },
  );

  test(
    'Reminders repeat in local time, honor weekdays and skip quiet hours',
    () {
      final zone = tz.getLocation('Asia/Phnom_Penh');
      final now = tz.TZDateTime(zone, 2026, 1, 5, 8, 1);
      final habits = [
        Habit('Read', 0, created: now, days: [1, 3]),
        Habit('Run', 0, created: now, reminder: 7 * 60),
        Habit('Sleep', 0, created: now, reminder: 22 * 60),
        Habit('Early', 0, created: now, reminder: 6 * 60 + 59),
      ];
      final plan = planReminders(habits, now, quiet: true, private: false);
      expect(plan.map((r) => r.next), [
        tz.TZDateTime(zone, 2026, 1, 6, 7),
        tz.TZDateTime(zone, 2026, 1, 7, 8),
        tz.TZDateTime(zone, 2026, 1, 12, 8),
      ]);
      expect(plan.map((r) => r.daily), [true, false, false]);
      expect(plan.first.body, contains('Run'));
      final hidden = planReminders(habits, now, quiet: false, private: true);
      expect(hidden.length, 5);
      expect(hidden.first.next, tz.TZDateTime(zone, 2026, 1, 5, 22));
      expect(hidden.every((r) => r.body == 'Time for your habit.'), isTrue);
    },
  );

  test(
    'Denial keeps the habit, edits replace alarms and ending a session clears them',
    () async {
      final scheduler = _Schedule()..blocked = true;
      final api = _Api();
      final m = Tracker(
        api: api,
        reminders: scheduler,
        deviceAuth: _Auth()..granted = true,
      );
      await m.reload();
      await m.saveHabit(Habit('Read', 0, created: m.today));
      expect(m.reminderStatus, ReminderStatus.blocked);
      expect(m.habits.single.name, 'Read');
      scheduler.blocked = false;
      await m.saveHabit(
        Habit('Write', 0, id: 1, created: m.today, reminder: 931),
      );
      expect(scheduler.scheduled.single.reminder, 931);
      await m.preference('lock', true);
      expect(scheduler.hidden, isTrue);
      await m.preference('notifications', false);
      expect(scheduler.scheduled, isEmpty);
      await m.preference('notifications', true);
      expect(scheduler.scheduled.single.name, 'Write');
      await m.remove(m.habits.single);
      expect(scheduler.scheduled, isEmpty);
      await m.saveHabit(Habit('Run', 0, created: m.today));
      await m.signOut();
      expect(scheduler.scheduled, isEmpty);
      await m.reload();
      await m.saveHabit(Habit('Jog', 0, created: m.today));
      api.expired = true;
      await expectLater(m.perform(m.reload), throwsA(isA<ApiError>()));
      expect(scheduler.scheduled, isEmpty);
    },
  );

  test('App Lock requires verification before saving either setting', () async {
    final api = _Api();
    final auth = _Auth();
    final m = Tracker(api: api, deviceAuth: auth);
    await m.reload();
    await expectLater(m.preference('lock', true), throwsA(isA<ApiError>()));
    expect(api.locked, isFalse);
    auth.granted = true;
    await m.preference('lock', true);
    expect(api.locked, isTrue);
    auth.granted = false;
    await expectLater(m.preference('lock', false), throwsA(isA<ApiError>()));
    expect(api.locked, isTrue);
    auth.granted = true;
    await m.preference('lock', false);
    m.lock();
    expect(m.locked, isFalse);
  });

  testWidgets(
    'Restored and resumed sessions remain covered after cancellation',
    (t) async {
      final auth = _Auth();
      final api = _Api()..locked = true;
      final m = Tracker(api: api, deviceAuth: auth);
      await m.reload();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpWidget(
        Session(
          model: m,
          child: MaterialApp(
            builder: (_, child) => LockGate(child: child!),
            home: const Scaffold(body: Text('My private habit')),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('My private habit'), findsNothing);
      expect(find.text('Cancelled'), findsOneWidget);
      auth.granted = true;
      await t.tap(find.text('Unlock Habit+'));
      await t.pumpAndSettle();
      expect(find.text('My private habit'), findsOneWidget);
      auth.granted = false;
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        t.binding.handleAppLifecycleStateChanged(state);
        await t.pump();
      }
      await t.pumpAndSettle();
      expect(auth.attempts, 3);
      expect(find.text('My private habit'), findsNothing);
      expect(find.text('Unlock Habit+'), findsOneWidget);
      expect(api.reads, 1);
      api.name = 'Updated while locked';
      auth.granted = true;
      await t.tap(find.text('Unlock Habit+'));
      await t.pumpAndSettle();
      expect(api.reads, 2);
      expect(m.displayName, 'Updated while locked');
    },
  );
}
