DateTime day(DateTime d, [int offset = 0]) =>
    DateTime.utc(d.year, d.month, d.day + offset);
String dateLabel(DateTime d) => d.toIso8601String().substring(0, 10);
