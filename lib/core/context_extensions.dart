import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:habit_tracker_app/core/api/habit_api.dart';
import 'package:habit_tracker_app/core/localization/translations.dart';
import 'package:habit_tracker_app/core/state/session.dart';
import 'package:habit_tracker_app/core/state/tracker.dart';

extension View on BuildContext {
  Tracker get model => Session.of(this);
  String tr(String s, [Map<String, Object> values = const {}]) =>
      translate(model.language, s, values);
  String weekday(int weekday, {bool compact = false}) {
    if (compact && model.language == 0) {
      return ['M', 'T', 'W', 'TH', 'F', 'S', 'S'][weekday - 1];
    }
    final locale = Localizations.localeOf(this).languageCode;
    return DateFormat.E(locale).dateSymbols.SHORTWEEKDAYS[weekday % 7];
  }

  double get scale => (MediaQuery.sizeOf(this).width / 440).clamp(.78, 1.0);
  Future<T?> open<T>(Widget page) =>
      Navigator.push<T>(this, MaterialPageRoute(builder: (_) => page));
  Future<bool> saveChange(Future<void> Function() action) async {
    try {
      await model.perform(action);
      return true;
    } on ApiError catch (e) {
      if (mounted) {
        message(
          model.language != 0 && !translations.containsKey(e.message)
              ? 'Check your input and try again.'
              : e.message,
        );
      }
      return false;
    }
  }

  void message(String text) => ScaffoldMessenger.of(this)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(tr(text))));
}
