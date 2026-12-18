import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/models/habit.dart';
import 'package:habit_tracker_app/core/widgets/detail.dart';
import 'package:habit_tracker_app/features/habits/new_habit_screen.dart';

Future<void> showHabit(BuildContext context, Habit habit) async {
  final m = context.model;
  final time = TimeOfDay(
    hour: habit.reminder ~/ 60,
    minute: habit.reminder % 60,
  );
  final days = habit.days.map(context.weekday).join(' · ');
  var note = habit.note;
  final saved = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(habit.name),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (habit.category.isNotEmpty) Text(c.tr(habit.category)),
            Text(days),
            Text(time.format(c)),
            if (m.online)
              TextButton.icon(
                onPressed: () => Navigator.pop(c, 'edit'),
                icon: const Icon(Icons.edit_outlined),
                label: Text(c.tr('Edit habit')),
              ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: note,
              onChanged: (text) => note = text,
              maxLength: 250,
              maxLines: 3,
              decoration: InputDecoration(labelText: c.tr('Notes')),
            ),
          ],
        ),
      ),
      actions: [
        if (m.online)
          TextButton(
            onPressed: () => Navigator.pop(c, 'delete'),
            child: Text(
              c.tr('Delete'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: Text(c.tr('Cancel')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(c, 'save'),
          child: Text(c.tr('Done')),
        ),
      ],
    ),
  );
  if (!context.mounted) return;
  if (saved == 'edit') {
    final navigator = Navigator.of(context);
    await context.open(
      Detail(
        'Edit habit',
        NewHabitScreen(
          () => navigator.pop(),
          existing: habit,
          initialNote: note,
        ),
      ),
    );
  } else if (saved == 'save') {
    await context.saveChange(() => m.changeNote(habit, note.trim()));
  } else if (saved == 'delete') {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(c.tr('Delete habit?')),
        content: Text(
          c.tr(
            'This will permanently remove “{habit}” and all its check-ins.',
            {'habit': habit.name},
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(c.tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(c.tr('Delete')),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.saveChange(() => m.remove(habit));
    }
  }
}
