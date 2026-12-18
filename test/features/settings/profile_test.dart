import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:habit_tracker_app/app/habit_app.dart';
import 'package:habit_tracker_app/core/state/tracker.dart';
import 'package:habit_tracker_app/core/widgets/avatar.dart';
import 'package:habit_tracker_app/features/settings/profile_photo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Profile image is square and persists separately from the habits',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final model = Tracker(prefs: prefs);
      final source = await rootBundle.load('assets/images/avatar.jpg');
      final photo = await profileThumbnail(Uint8List.sublistView(source));
      final codec = await ui.instantiateImageCodec(photo);
      final image = (await codec.getNextFrame()).image;
      expect([image.width, image.height], [256, 256]);
      image.dispose();
      codec.dispose();
      await model.saveProfile('  Dara Lin  ', photo);
      model.toggle(model.habits.first);
      final restored = Tracker(prefs: prefs);
      expect(restored.displayName, 'Dara Lin');
      expect(restored.avatar, orderedEquals(photo));
      expect(Tracker(prefs: prefs, green: true).avatar, isNull);
      restored.clear();
      final cleared = Tracker(prefs: prefs);
      expect(cleared.avatar, isNull);
      expect(cleared.displayName, 'Onin Phal');
    },
  );

  testWidgets(
    'Pencil opens editor, validates names, cancels and saves to both screens',
    (t) async {
      t.view.physicalSize = const Size(375, 812);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final model = Tracker();
      final source = await rootBundle.load('assets/images/avatar.jpg');
      await model.saveProfile('Dara', Uint8List.sublistView(source));
      await t.pumpWidget(HabitApp(model));
      await t.pumpAndSettle();
      Future<void> tap(Finder finder) async {
        await t.tap(finder);
        await t.pumpAndSettle();
      }

      await tap(find.text('Login').last);
      await tap(find.text('Profile'));
      await tap(find.byTooltip('Edit profile'));
      expect(find.text('Change photo'), findsOneWidget);
      await tap(find.text('Reset photo'));
      await t.enterText(find.byType(TextFormField), ' ');
      await tap(find.text('Save'));
      expect(find.text('Enter your name'), findsOneWidget);
      await tap(find.text('Cancel'));
      expect(model.displayName, 'Dara');
      expect(model.avatar, isNotNull);
      await tap(find.byTooltip('Edit profile'));
      await tap(find.text('Reset photo'));
      await t.enterText(find.byType(TextFormField), 'Dara Lin');
      await tap(find.text('Save'));
      expect(find.text('Dara Lin'), findsOneWidget);
      expect(model.avatar, isNull);
      await tap(find.text('Today'));
      expect(find.text('Dara Lin'), findsOneWidget);
      expect(t.widget<Avatar>(find.byType(Avatar)).photo, isNull);
      await t.pumpWidget(const SizedBox());
    },
  );
}
