import 'package:habit_tracker_app/core/utils/dates.dart';

const daily = [1, 2, 3, 4, 5, 6, 7];
const shades = [
  0xfff9dda5,
  0xffe6bde7,
  0xffc7eaff,
  0xfffccbe4,
  0xfff3cabe,
  0xffedf6d6,
];

class Habit {
  Habit(
    this.name,
    this.color, {
    this.id,
    this.icon,
    this.category = '',
    this.note = '',
    this.reminder = 480,
    this.days = daily,
    this.history = const [],
    required this.created,
    Set<DateTime>? dates,
  }) : dates = dates ?? {};
  final String name, category;
  String note;
  final int color, reminder;
  final int? id, icon;
  final List<int> days;
  final List<({String until, List<int> days})> history;
  final DateTime created;
  final Set<DateTime> dates;

  bool due(DateTime date) {
    if (date.isBefore(created)) return false;
    // Earlier check-ins also count when the pre-upgrade schedule is unknown.
    if (dates.contains(date)) return true;
    if (history.isNotEmpty) {
      final key = dateLabel(date);
      for (final period in history) {
        if (key.compareTo(period.until) < 0) {
          return period.days.contains(date.weekday);
        }
      }
    }
    return days.contains(date.weekday);
  }

  int streak(DateTime today) {
    var n = 0;
    for (var d = today; !d.isBefore(created); d = day(d, -1)) {
      if (!due(d)) continue;
      if (dates.contains(d)) {
        n++;
      } else if (d != today) {
        break;
      }
    }
    return n;
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'color': color,
    'icon': icon,
    'category': category,
    'note': note,
    'reminder': reminder,
    'days': days,
    if (history.isNotEmpty)
      'schedule_history': [
        for (final period in history)
          {'until': period.until, 'days': period.days},
      ],
    'created': created.toIso8601String(),
    'dates': dates.map((d) => d.toIso8601String()).toList(),
  };
  factory Habit.fromJson(Map<String, dynamic> j) => Habit(
    j['name'],
    j['color'],
    id: j['id'],
    icon: j['icon'],
    category: j['category'],
    note: j['note'] ?? '',
    reminder: j['reminder'],
    days: List<int>.from(j['days']),
    history: [
      for (final period in j['schedule_history'] ?? const [])
        (
          until: period['until'] as String,
          days: List<int>.from(period['days']),
        ),
    ],
    created: day(DateTime.parse(j['created'])),
    dates: {for (String d in j['dates']) day(DateTime.parse(d))},
  );
}
