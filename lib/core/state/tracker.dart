import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:habit_tracker_app/core/api/habit_api.dart';
import 'package:habit_tracker_app/core/localization/translations.dart';
import 'package:habit_tracker_app/core/models/habit.dart';
import 'package:habit_tracker_app/core/utils/dates.dart';
import 'package:habit_tracker_app/core/state/device_auth.dart';
import 'package:habit_tracker_app/core/state/reminders.dart';

class Tracker extends ChangeNotifier {
  Tracker({
    this.api,
    this.info,
    this.languagePrefs,
    this.prefs,
    this.reminders,
    this.deviceAuth,
    this.green = false,
    DateTime? now,
  }) : today = day(now ?? DateTime.now()) {
    if (api != null) {
      language = languagePrefs?.getInt('loginLanguage') ?? 0;
      return;
    }
    final profile = prefs?.getString(_profileKey);
    if (profile != null) {
      final data = jsonDecode(profile) as Map<String, dynamic>;
      _displayName = data['name'] as String?;
      final photo = data['photo'] as String?;
      if (photo != null) _avatar = base64Decode(photo);
    }
    final raw = prefs?.getString(storageKey);
    if (raw != null) {
      final j = jsonDecode(raw);
      habits.addAll([for (final h in j['habits']) Habit.fromJson(h)]);
      flags.addAll(Map<String, bool>.from(j['flags']));
      unit = j['unit'];
      language = j['language'];
    } else {
      final names = green
          ? [
              'Morning Meditation',
              'Hydrate (2L Water)',
              'Stretch & Core Workout',
              'Read 15 Pages',
              'Journaling Session',
            ]
          : [
              'Morning run',
              'Read 20 pages',
              'Meditate',
              'Drink water',
              'No phone',
              'Sleep 11pm',
            ];
      for (var i = 0; i < names.length; i++) {
        final n = (green ? [18, 12, 8, 4, 6] : [12, 7, 21, 5, 3, 8])[i];
        final start = i < (green ? 3 : 4) ? 0 : 1;
        habits.add(
          Habit(
            names[i],
            shades[i],
            created: day(today, -30),
            dates: {for (int k = start; k < n + start; k++) day(today, -k)},
          ),
        );
      }
    }
  }
  final PackageInfo? info;
  final SharedPreferences? languagePrefs;
  final SharedPreferences? prefs;
  int _sessionEpoch = 0;
  int get sessionEpoch => _sessionEpoch;
  final HabitApi? api;
  bool get online => api != null;
  String? email;
  final DeviceAuth? deviceAuth;
  final Reminders? reminders;
  bool _locked = false;
  bool get locked => _locked;
  ReminderStatus reminderStatus = ReminderStatus.ready;
  Future<void> _reminderQueue = Future.value();

  void lock() {
    if (online && flags['lock']! && !_locked) {
      _locked = true;
      notifyListeners();
    }
  }

  Future<void> _verify(String reason) async {
    final auth = deviceAuth;
    if (auth == null) {
      throw const ApiError('Device authentication is unavailable.');
    }
    await auth.verify(translate(language, reason));
  }

  Future<void> unlock() async {
    if (!_locked) return;
    await _verify('Unlock Habit+ to view your habits');
    _locked = false;
    notifyListeners();
  }

  Future<void> syncReminders({bool request = false, bool precise = false}) {
    final service = reminders;
    if (service == null) return Future.value();
    // A permission prompt can resume the app during an earlier sync.
    // Serialize updates so that sign-out always clears the final schedule.
    return _reminderQueue = _reminderQueue.then((_) async {
      final previous = reminderStatus;
      try {
        reminderStatus = await service.sync(
          List.of(habits),
          enabled: email != null && flags['notifications']!,
          quiet: flags['quiet']!,
          language: language,
          private: flags['lock']!,
          request: request,
          precise: precise,
        );
      } catch (error) {
        debugPrint('Reminder scheduling failed: ${error.runtimeType}');
        reminderStatus = ReminderStatus.failed;
      }
      if (previous != reminderStatus) notifyListeners();
    });
  }

  bool _writing = false;
  bool _refreshPending = false;

  // A lifecycle event can arrive while a permission prompt or a save is open.
  Future<void> refreshFromServer() async {
    if (!online || email == null) return;
    if (locked) return;
    if (_writing) {
      _refreshPending = true;
      return;
    }
    _refreshPending = false;
    try {
      await perform(reload);
    } on ApiError catch (error) {
      // Keep the last complete snapshot and its alarms on connection failures.
      if (!error.expired) await syncReminders();
    }
  }

  Future<void> perform(Future<void> Function() action) async {
    if (_writing) {
      throw const ApiError('Please wait for the current change to finish.');
    }
    _writing = true;
    try {
      await action();
    } on ApiError catch (e) {
      if (e.expired) {
        _reset();
        await syncReminders();
      }
      rethrow;
    } finally {
      _writing = false;
      if (_refreshPending && !locked) unawaited(refreshFromServer());
    }
  }

  Future<void> reload() async {
    final account = await api!.request('GET', '/me');
    final list = await api!.request('GET', '/habits');
    final loaded = [for (final item in list['data']) Habit.fromJson(item)];
    final needsLock = email != account['email'] || !flags['lock']!;
    _displayName = account['name'];
    email = account['email'];
    _avatar = account['photo'] == null ? null : base64Decode(account['photo']);
    final settings = account['settings'];
    language = settings['language'];
    languagePrefs?.setInt('loginLanguage', language);
    unit = settings['unit'];
    flags.updateAll((key, _) => settings[key] as bool);
    _locked = flags['lock']! && (needsLock || _locked);
    habits
      ..clear()
      ..addAll(loaded);
    notifyListeners();
    await syncReminders();
  }

  Future<void> signOut({bool delete = false}) async {
    if (api != null) {
      if (delete) {
        await api!.request('DELETE', '/me');
      } else {
        try {
          await api!.request('POST', '/logout');
        } on ApiError {
          // Recovery must also work when this device cannot reach the server.
          if (!locked) rethrow;
        }
      }
      await api!.forget();
    }
    clear();
    await syncReminders();
  }

  Future<void> saveHabit(Habit habit) async {
    final id = habit.id;
    if (api != null) {
      final result = await api!.request(
        id == null ? 'POST' : 'PATCH',
        id == null ? '/habits' : '/habits/$id',
        habit.toJson()
          ..remove('dates')
          ..remove('schedule_history')
          ..['utc_offset'] = DateTime.now().timeZoneOffset.inMinutes
          ..['created'] = dateLabel(habit.created),
      );
      habit = Habit.fromJson(result['data']);
    }
    final index = id == null ? -1 : habits.indexWhere((h) => h.id == id);
    if (index < 0) {
      habits.insert(0, habit);
    } else {
      habits[index] = habit;
    }
    save();
    await syncReminders(request: true);
  }

  Future<void> changeNote(Habit habit, String note) async {
    if (api != null) {
      await api!.request('PATCH', '/habits/${habit.id}', {'note': note});
    }
    if (online) {
      final index = habits.indexWhere((h) => h.id == habit.id);
      if (index < 0) return reload();
      habits[index].note = note;
    } else {
      habit.note = note;
    }
    save();
  }

  Future<void> remove(Habit habit) async {
    if (api != null) await api!.request('DELETE', '/habits/${habit.id}');
    habits.removeWhere((h) => online ? h.id == habit.id : h == habit);
    save();
    await syncReminders();
  }

  Future<void> preference(String key, Object value) async {
    if (online && key == 'lock') {
      await _verify(
        value == true
            ? 'Enable App Lock for Habit+'
            : 'Turn off App Lock for Habit+',
      );
    }
    if (api != null) {
      await api!.request('PATCH', '/me', {
        'settings': {key: value},
      });
    }
    if (key == 'unit') {
      unit = value as int;
    } else if (key == 'language') {
      language = value as int;
      languagePrefs?.setInt('loginLanguage', language);
    } else {
      flags[key] = value as bool;
    }
    save();
    if (key == 'language' ||
        key == 'notifications' ||
        key == 'quiet' ||
        key == 'lock') {
      await syncReminders(request: key == 'notifications' && value == true);
    }
  }

  final bool green;
  String get storageKey => green ? 'green.v1' : 'habit.v1';
  // Keep the thumbnail separate so checking off a habit never rewrites it.
  String get _profileKey => '$storageKey.profile';
  String? _displayName;
  Uint8List? _avatar;
  String get displayName => _displayName ?? (green ? 'Maya Lin' : 'Onin Phal');
  Uint8List? get avatar => _avatar;

  Future<void> saveProfile(String name, Uint8List? photo) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(name, 'name');
    if (api != null) {
      await api!.request('PATCH', '/me', {
        'name': trimmed,
        'photo': photo == null ? null : base64Encode(photo),
      });
    } else if (prefs != null) {
      final saved = await prefs!.setString(
        _profileKey,
        jsonEncode({
          'name': trimmed,
          if (photo != null) 'photo': base64Encode(photo),
        }),
      );
      if (!saved) throw StateError('Profile could not be saved');
    }
    _displayName = trimmed;
    _avatar = photo;
    notifyListeners();
  }

  DateTime today;
  final habits = <Habit>[];
  final flags = {
    'notifications': true,
    'quiet': false,
    'lock': false,
    'hide': false,
    'analytics': false,
  };
  int unit = 0, language = 0;
  List<Habit> get scheduled => habits.where((h) => h.due(today)).toList();
  int get done => scheduled.where((h) => h.dates.contains(today)).length;
  int get best => habits.fold(
    0,
    (best, h) => h.streak(today) > best ? h.streak(today) : best,
  );
  void refresh() {
    final now = day(DateTime.now());
    if (now != today) {
      today = now;
      unawaited(syncReminders());
      notifyListeners();
    }
  }

  void save() {
    prefs?.setString(
      storageKey,
      jsonEncode({
        'habits': habits,
        'flags': flags,
        'unit': unit,
        'language': language,
      }),
    );
    notifyListeners();
  }

  Future<void> toggle(Habit h) async {
    final date = today;
    if (!h.due(date)) return;
    final done = h.dates.contains(date);
    if (api != null) {
      await api!.request(
        done ? 'DELETE' : 'PUT',
        '/habits/${h.id}/completions/${dateLabel(date)}',
      );
    }
    if (done) {
      h.dates.remove(date);
    } else {
      h.dates.add(date);
    }
    save();
    await syncReminders();
  }

  void clear() {
    prefs?.remove(_profileKey);
    _reset();
  }

  void _reset() {
    _sessionEpoch++;
    _refreshPending = false;
    _locked = false;
    email = null;
    _displayName = null;
    _avatar = null;
    habits.clear();
    unit = 0;
    if (!online) language = 0;
    flags.updateAll((k, v) => k == 'notifications');
    save();
  }
}
