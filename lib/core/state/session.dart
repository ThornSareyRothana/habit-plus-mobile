import 'package:flutter/widgets.dart';

import 'package:habit_tracker_app/core/state/tracker.dart';

class Session extends InheritedNotifier<Tracker> {
  const Session({super.key, required Tracker model, required super.child})
    : super(notifier: model);
  static Tracker of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Session>()!.notifier!;
}
