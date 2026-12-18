import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';
import 'package:habit_tracker_app/core/widgets/detail.dart';
import 'package:habit_tracker_app/core/widgets/panel.dart';

class LanguagesScreen extends StatelessWidget {
  const LanguagesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = context.model;
    const names = ['English', 'ភាសាខ្មែរ', '한국어', '中文', '日本語'];
    const english = ['English', 'Khmer', 'Korean', 'Chinese', 'Japanese'];
    return Detail(
      'Languages',
      ListView(
        children: [
          const SizedBox(height: 48),
          Text(context.tr('APP LANGUAGE')),
          const SizedBox(height: 28),
          Panel(
            border: true,
            child: Column(
              children: [
                for (int i = 0; i < 5; i++) ...[
                  if (i != 0) const Divider(),
                  ListTile(
                    onTap: () {
                      context.saveChange(() => m.preference('language', i));
                    },
                    title: Text(names[i], style: font(19, weight: bold)),
                    subtitle: Text(context.tr(english[i])),
                    trailing: i == m.language
                        ? const Icon(Icons.check, color: violet)
                        : null,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            context.tr(
              'The language changes right away. Your data stays the same.',
            ),
          ),
        ],
      ),
    );
  }
}
