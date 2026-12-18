import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/models/habit.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';
import 'package:habit_tracker_app/core/widgets/action_button.dart';
import 'package:habit_tracker_app/core/widgets/panel.dart';
import 'package:habit_tracker_app/features/habits/habit_icons.dart';

class NewHabitScreen extends StatefulWidget {
  const NewHabitScreen(
    this.finish, {
    this.existing,
    this.initialNote,
    super.key,
  });
  final Habit? existing;
  final String? initialNote;
  final VoidCallback finish;
  @override
  State<NewHabitScreen> createState() => _NewHabitScreenState();
}

class _NewHabitScreenState extends State<NewHabitScreen> {
  final name = TextEditingController();
  String category = 'Choose';
  TimeOfDay time = const TimeOfDay(hour: 8, minute: 0);
  int? icon;
  int schedule = 0;
  Set<int> days = daily.toSet();
  String note = '';
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final habit = widget.existing;
    if (habit == null) return;
    name.text = habit.name;
    category = habit.category.isEmpty ? 'Choose' : habit.category;
    time = TimeOfDay(hour: habit.reminder ~/ 60, minute: habit.reminder % 60);
    icon = habit.icon;
    days = habit.days.toSet();
    schedule = switch ((days.toList()..sort()).join()) {
      '1234567' => 0,
      '12345' => 1,
      '67' => 2,
      _ => 3,
    };
    note = widget.initialNote ?? habit.note;
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (saving) return;
    if (name.text.trim().isEmpty) {
      context.message('Enter a habit name');
      return;
    }
    if (days.isEmpty) {
      context.message('Select at least one day');
      return;
    }
    final m = context.model;
    final original = widget.existing;
    final habit = Habit(
      name.text.trim(),
      original != null && icon == original.icon
          ? original.color
          : shades[(icon ?? m.habits.length) % 6],
      id: original?.id,
      note: note.trim(),
      dates: original?.dates,
      icon: icon,
      created: original?.created ?? m.today,
      category: category == 'Choose' ? '' : category,
      reminder: time.hour * 60 + time.minute,
      days: days.toList()..sort(),
    );
    setState(() => saving = true);
    final saved = await context.saveChange(() => m.saveHabit(habit));
    if (!mounted) return;
    setState(() => saving = false);
    if (!saved) return;
    if (m.online && m.reminderStatus.message != null) {
      context.message(m.reminderStatus.message!);
    }
    if (original != null) {
      widget.finish();
      return;
    }
    if (!habit.days.contains(m.today.weekday)) {
      context.message("Saved. See all shows habits scheduled for other days.");
    }
    FocusScope.of(context).unfocus();
    setState(() {
      name.clear();
      category = 'Choose';
      time = const TimeOfDay(hour: 8, minute: 0);
      icon = null;
      schedule = 0;
      days = daily.toSet();
    });
    widget.finish();
  }

  Future<void> reminder() async {
    final result = await showTimePicker(context: context, initialTime: time);
    if (result != null && mounted) setState(() => time = result);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.scale, green = context.model.green;
    final editing = widget.existing != null;
    final categories = {
      'Choose',
      'Health',
      'Fitness',
      'Learning',
      'Mindfulness',
      'Work',
      'Other',
      category,
    };
    final color = green ? mint : violet;
    final normal = font(
      green ? 13 : 20 * s,
      color: green ? Colors.black54 : const Color(0xff6d6b6b),
      weight: strong,
    );
    Widget caption(String text) => Padding(
      padding: EdgeInsets.only(top: 12 * s, bottom: 12 * s),
      child: Text(context.tr(text), style: normal),
    );
    Widget row(String label, Widget child) => Container(
      constraints: BoxConstraints(minHeight: 68 * s),
      padding: EdgeInsets.symmetric(horizontal: 24 * s),
      child: Row(
        children: [
          Expanded(child: Text(context.tr(label), style: normal)),
          SizedBox(width: (editing ? 143 : 168) * s, child: child),
        ],
      ),
    );
    Widget box(Widget child) => Container(
      height: 43 * s,
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: 12 * s),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(width: .8, color: Colors.grey),
        borderRadius: BorderRadius.circular(10),
      ),
      child: child,
    );
    Widget pill(String text, bool selected, VoidCallback tap) => Expanded(
      child: GestureDetector(
        onTap: tap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 37 * s,
          alignment: Alignment.center,
          margin: EdgeInsets.symmetric(horizontal: 4 * s, vertical: 3 * s),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: selected ? color : const Color(0xfff7f7f7),
            border: Border.all(
              color: selected ? color : Colors.black38,
              width: .6,
            ),
          ),
          child: FittedBox(
            child: Text(
              context.tr(text),
              style: font(
                12 * s,
                color: selected ? Colors.white : Colors.black54,
              ),
            ),
          ),
        ),
      ),
    );
    final field = TextField(
      controller: name,
      textInputAction: TextInputAction.done,
      decoration: InputDecoration.collapsed(
        hintText: context.tr('Habit name'),
        hintStyle: font(15 * s, color: Colors.black38),
      ),
    );
    final clock = GestureDetector(
      onTap: reminder,
      child: box(
        FittedBox(
          child: Text(
            time.format(context),
            style: font(24 * s, weight: strong),
          ),
        ),
      ),
    );
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        22 * s,
        30 * s,
        22 * s,
        22 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      children: [
        if (green)
          Row(
            children: [
              BackButton(onPressed: widget.finish),
              Expanded(
                child: Center(
                  child: Text(
                    context.tr('Create New Habit'),
                    style: const TextStyle(fontSize: 20, fontWeight: bold),
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          )
        else if (!editing)
          Padding(
            padding: EdgeInsets.fromLTRB(16 * s, 0, 0, 24 * s),
            child: Text(
              context.tr('New habit'),
              style: font(24 * s, color: Colors.white, weight: strong),
            ),
          ),
        if (green) ...[
          caption('HABIT NAME'),
          box(field),
        ] else ...[
          caption('Basic Info'),
          Panel(
            radius: 10,
            child: Column(
              children: [
                row('Name', box(field)),
                const Divider(),
                row(
                  'Category',
                  box(
                    DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: category,
                        isExpanded: true,
                        icon: const Icon(Icons.chevron_right, size: 18),
                        items: [
                          for (final c in categories)
                            DropdownMenuItem(
                              value: c,
                              child: Text(context.tr(c), style: font(16 * s)),
                            ),
                        ],
                        onChanged: (v) => setState(() => category = v!),
                      ),
                    ),
                  ),
                ),
                const Divider(),
                row('Reminder', clock),
              ],
            ),
          ),
        ],
        caption(green ? 'CHOOSE AN ICON' : 'Icon'),
        Panel(
          radius: 10,
          padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 10 * s),
          child: GridView.count(
            primary: false,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            crossAxisCount: green ? 4 : 6,
            childAspectRatio: green ? 1.4 : 1.1,
            children: [
              for (int i = 0; i < (green ? 8 : habitIcons.length); i++)
                Center(
                  child: IconButton(
                    isSelected: icon == i,
                    style: IconButton.styleFrom(
                      backgroundColor: icon == i
                          ? color.withValues(alpha: .2)
                          : paper,
                      foregroundColor: icon == i ? color : Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    onPressed: () => setState(() => icon = i),
                    icon: Icon(habitIcons[i], size: 26 * s),
                  ),
                ),
            ],
          ),
        ),
        caption(green ? 'FREQUENCY' : 'Schedule'),
        Panel(
          radius: 10,
          padding: EdgeInsets.symmetric(vertical: 10 * s, horizontal: 10 * s),
          child: Column(
            children: [
              Row(
                children: [
                  for (int i = 0; i < 4; i++)
                    pill(
                      ['Daily', 'Weekdays', 'Weekend', 'Custom'][i],
                      schedule == i,
                      () => setState(() {
                        schedule = i;
                        days = switch (i) {
                          0 => daily.toSet(),
                          1 => {1, 2, 3, 4, 5},
                          2 => {6, 7},
                          _ => <int>{},
                        };
                      }),
                    ),
                ],
              ),
              if (!green || schedule == 3)
                Row(
                  children: [
                    for (int i = 1; i <= 7; i++)
                      pill(
                        context.weekday(i, compact: true),
                        schedule == 3 && days.contains(i),
                        () => setState(() {
                          if (schedule != 3) days.clear();
                          schedule = 3;
                          if (!days.remove(i)) days.add(i);
                        }),
                      ),
                  ],
                ),
            ],
          ),
        ),
        if (green) ...[caption('REMINDER TIME'), row('Set daily alert', clock)],
        if (editing) ...[
          caption('Notes'),
          Panel(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TextFormField(
                initialValue: note,
                onChanged: (value) => note = value,
                maxLength: 250,
                maxLines: 3,
              ),
            ),
          ),
        ],
        SizedBox(height: 17 * s),
        ActionButton(
          saving
              ? 'Saving…'
              : editing
              ? 'Save changes'
              : green
              ? 'Create Habit'
              : 'Add Habit',
          submit,
          secondary: !green,
        ),
      ],
    );
  }
}
