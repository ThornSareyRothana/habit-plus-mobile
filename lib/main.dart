import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:habit_tracker_app/app/habit_app.dart';
import 'package:habit_tracker_app/core/api/habit_api.dart';
import 'package:habit_tracker_app/core/state/tracker.dart';
import 'package:habit_tracker_app/core/state/reminders.dart';
import 'package:habit_tracker_app/core/state/device_auth.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const green = bool.fromEnvironment('GREEN');
  const demo = bool.fromEnvironment('DEMO') || green;
  final model = demo
      ? Tracker(prefs: await SharedPreferences.getInstance(), green: green)
      : Tracker(
          api: HabitApi(),
          reminders: Reminders(),
          deviceAuth: DeviceAuth(),
        );
  if (demo) model.save();
  runApp(HabitApp(model));
}
