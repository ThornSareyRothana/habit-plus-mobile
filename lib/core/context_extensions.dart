import 'package:flutter/material.dart';

import 'package:habit_tracker_app/app/routes.dart';
import 'package:habit_tracker_app/core/api/habit_api.dart';
import 'package:habit_tracker_app/core/localization/translations.dart';
import 'package:habit_tracker_app/core/state/session.dart';
import 'package:habit_tracker_app/core/state/tracker.dart';

extension View on BuildContext {
  Tracker get model => Session.of(this);
  String tr(String s) =>
      model.language == 0 ? s : translations[s]?[model.language - 1] ?? s;
  double get scale => (MediaQuery.sizeOf(this).width / 440).clamp(.78, 1.0);
  Future<T?> open<T>(Widget page) =>
      Navigator.push<T>(this, MaterialPageRoute(builder: (_) => page));
  Future<bool> saveChange(Future<void> Function() action) async {
    try {
      await model.perform(action);
      return true;
    } on ApiError catch (e) {
      if (mounted) {
        if (e.expired) {
          Navigator.of(
            this,
          ).pushNamedAndRemoveUntil(AppRoutes.auth, (_) => false);
        }
        message(e.message);
      }
      return false;
    }
  }

  void message(String text) => ScaffoldMessenger.of(this)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
