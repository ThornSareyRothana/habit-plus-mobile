import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/widgets.dart' as pw;

import 'package:habit_tracker_app/core/state/tracker.dart';
import 'package:habit_tracker_app/core/utils/dates.dart';

const formats = ['CSV', 'JSON', 'PDF'];
const ranges = ['Last 30 days', 'Last year', 'All time'];
const sections = ['Habits and streaks', 'Water intake', 'Notes'];

Future<Uint8List> buildExport(
  Tracker m,
  int format,
  int range,
  List<bool> include,
) async {
  final since = switch (range) {
    0 => day(m.today, -29),
    1 => DateTime.utc(m.today.year - 1, m.today.month, m.today.day),
    _ => null,
  };
  final rows = <Map<String, dynamic>>[];
  for (final h in m.habits) {
    final water = h.name.toLowerCase().contains('water');
    if (!include[0] &&
        !(include[1] && water) &&
        !(include[2] && h.note.isNotEmpty)) {
      continue;
    }
    final dates =
        h.dates
            .where((d) => since == null || !d.isBefore(since))
            .map(dateLabel)
            .toList()
          ..sort();
    rows.add({
      'Habit': h.name,
      'Category': h.category,
      if (include[0]) 'Current streak': h.streak(m.today),
      if (include[0]) 'Completed dates': dates.join(', '),
      if (include[1]) 'Water check-ins': water ? dates.length : '',
      if (include[2]) 'Notes': h.note,
    });
  }
  if (format == 1) {
    return utf8.encode(
      const JsonEncoder.withIndent(
        '  ',
      ).convert({'range': ranges[range], 'habits': rows}),
    );
  }
  if (format == 2) {
    final typeface = pw.Font.ttf(
      await rootBundle.load('assets/fonts/InriaSerif-Regular.ttf'),
    );
    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(base: typeface, bold: typeface),
    );
    pdf.addPage(
      pw.MultiPage(
        build: (_) => [
          pw.Header(text: 'Habit+ | ${ranges[range]}'),
          if (rows.isEmpty)
            pw.Text('No records')
          else
            for (final row in rows) ...[
              for (final entry in row.entries)
                pw.Text('${entry.key}: ${entry.value}'),
              pw.Divider(),
            ],
        ],
      ),
    );
    return pdf.save();
  }
  String cell(Object value) {
    var s = value.toString();
    if (RegExp(r'^[=+@\-\t\r]').hasMatch(s)) s = "'$s";
    return '"${s.replaceAll('"', '""')}"';
  }

  final data = [
    if (rows.isNotEmpty) rows.first.keys else ['No records'],
    for (final row in rows) row.values,
  ];
  return utf8.encode(
    data.map((r) => r.map((v) => cell(v)).join(',')).join('\r\n'),
  );
}
