import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:habit_tracker_app/core/state/tracker.dart';
import 'package:habit_tracker_app/features/data_export/export_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (index, format) in formats.indexed) {
    test('Export habits as $format', () async {
      final tracker = Tracker(now: DateTime(2026, 12, 18));
      final data = await buildExport(tracker, index, 0, [true, false, false]);
      switch (format) {
        case 'CSV':
          expect(utf8.decode(data), contains('Meditate'));
        case 'JSON':
          expect(jsonDecode(utf8.decode(data))['habits'].length, 6);
        case 'PDF':
          expect(ascii.decode(data.take(4).toList()), '%PDF');
      }
    });
  }
}
