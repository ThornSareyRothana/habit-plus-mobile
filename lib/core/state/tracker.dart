import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:habit_tracker_app/core/api/habit_api.dart';
import 'package:habit_tracker_app/core/models/habit.dart';
import 'package:habit_tracker_app/core/utils/dates.dart';

class Tracker extends ChangeNotifier {
  Tracker({this.api, this.prefs, this.green = false, DateTime? now})
    : today = day(now ?? DateTime.now()) {
    if (api != null) return;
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
  final SharedPreferences? prefs;
  final HabitApi? api;
  bool get online => api != null;
  String? email;
  bool _writing = false;

  Future<void> perform(Future<void> Function() action) async {
    if (_writing) {
      throw const ApiError('Please wait for the current change to finish.');
    }
    _writing = true;
    try {
      await action();
    } on ApiError catch (e) {
      if (e.expired) _reset();
      rethrow;
    } finally {
      _writing = false;
    }
  }

  Future<void> reload() async {
    final account = await api!.request('GET', '/me');
    final list = await api!.request('GET', '/habits');
    final loaded = [for (final item in list['data']) Habit.fromJson(item)];
    _displayName = account['name'];
    email = account['email'];
    _avatar = account['photo'] == null ? null : base64Decode(account['photo']);
    final settings = account['settings'];
    language = settings['language'];
    unit = settings['unit'];
    flags.updateAll((key, _) => settings[key] as bool);
    habits
      ..clear()
      ..addAll(loaded);
    notifyListeners();
  }

  Future<void> signOut({bool delete = false}) async {
    if (api != null) {
      if (delete) {
        await api!.request('DELETE', '/me');
      } else {
        await api!.request('POST', '/logout');
      }
      await api!.forget();
    }
    clear();
  }

  Future<void> saveHabit(Habit habit) async {
    final id = habit.id;
    if (api != null) {
      final result = await api!.request(
        id == null ? 'POST' : 'PATCH',
        id == null ? '/habits' : '/habits/$id',
        habit.toJson()
          ..remove('dates')
          ..['created'] = dateLabel(habit.created),
      );
      habit = Habit.fromJson(result['data']);
    }
    if (id == null) {
      habits.insert(0, habit);
    } else {
      habits[habits.indexWhere((h) => h.id == id)] = habit;
    }
    save();
  }

  Future<void> changeNote(Habit habit, String note) async {
    if (api != null) {
      await api!.request('PATCH', '/habits/${habit.id}', {'note': note});
    }
    habit.note = note;
    save();
  }

  Future<void> remove(Habit habit) async {
    if (api != null) await api!.request('DELETE', '/habits/${habit.id}');
    habits.remove(habit);
    save();
  }

  Future<void> preference(String key, Object value) async {
    if (api != null) {
      await api!.request('PATCH', '/me', {
        'settings': {key: value},
      });
    }
    if (key == 'unit') {
      unit = value as int;
    } else if (key == 'language') {
      language = value as int;
    } else {
      flags[key] = value as bool;
    }
    save();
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
  }

  void clear() {
    prefs?.remove(_profileKey);
    _reset();
  }

  void _reset() {
    email = null;
    _displayName = null;
    _avatar = null;
    habits.clear();
    unit = language = 0;
    flags.updateAll((k, v) => k == 'notifications');
    save();
  }
}
