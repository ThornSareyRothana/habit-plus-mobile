import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:habit_tracker_app/core/localization/translations.dart';

import 'package:habit_tracker_app/app/home_shell.dart';
import 'package:habit_tracker_app/app/routes.dart';
import 'package:habit_tracker_app/app/lock_gate.dart';
import 'package:habit_tracker_app/core/state/session.dart';
import 'package:habit_tracker_app/core/state/tracker.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';
import 'package:habit_tracker_app/features/auth/auth_screen.dart';
import 'package:habit_tracker_app/features/auth/splash_screen.dart';

class HabitApp extends StatelessWidget {
  const HabitApp(this.model, {super.key});
  final Tracker model;
  @override
  Widget build(BuildContext context) => Session(
    model: model,
    child: ListenableBuilder(
      listenable: model,
      builder: (_, _) => MaterialApp(
        // Drop the entire private route stack on sign-out or token expiry.
        key: ValueKey(model.sessionEpoch),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: languageCodes.map((code) => Locale(code)),
        locale: Locale(languageCodes[model.language]),
        title: 'Habit+',
        debugShowCheckedModeBanner: false,
        theme: appTheme(green: model.green),
        builder: (_, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: LockGate(child: child!),
        ),
        home: model.sessionEpoch > 0
            ? const AuthScreen()
            : model.green
            ? const HomeShell()
            : const SplashScreen(next: AuthScreen()),
        routes: {
          AppRoutes.loading: (_) =>
              const SplashScreen(loading: true, next: HomeShell()),
        },
      ),
    ),
  );
}
