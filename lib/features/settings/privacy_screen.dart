import 'package:flutter/material.dart';

import 'package:habit_tracker_app/app/routes.dart';
import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';
import 'package:habit_tracker_app/core/widgets/action_button.dart';
import 'package:habit_tracker_app/core/widgets/detail.dart';
import 'package:habit_tracker_app/core/widgets/panel.dart';
import 'package:habit_tracker_app/features/data_export/export_screen.dart';
import 'package:habit_tracker_app/features/settings/widgets/setting_row.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});
  Future<void> confirm(BuildContext context) async {
    final answer = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Panel(
            radius: 32,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.tr('Delete your account?'),
                  style: font(22, weight: strong),
                ),
                const SizedBox(height: 12),
                Text(
                  c.tr(
                    c.model.online
                        ? 'This permanently deletes your account, habits, check-ins and profile on the server. You can export your data first.'
                        : 'This permanently removes your local habits and history. You can export your data first.',
                  ),
                ),
                const SizedBox(height: 54),
                ActionButton(
                  'Export data first',
                  () => Navigator.pop(c, 'export'),
                ),
                const SizedBox(height: 10),
                ActionButton('Cancel', () => Navigator.pop(c), secondary: true),
                const SizedBox(height: 10),
                ActionButton(
                  'Delete account',
                  () => Navigator.pop(c, 'delete'),
                  danger: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!context.mounted) return;
    if (answer == 'export') context.open(const ExportScreen());
    if (answer == 'delete') {
      final m = context.model;
      if (!await context.saveChange(() => m.signOut(delete: true)) ||
          !context.mounted) {
        return;
      }
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(AppRoutes.auth, (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget title(String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Text(context.tr(text)),
    );
    return Detail(
      'Privacy & Security',
      ListView(
        children: [
          const SizedBox(height: 26),
          title('SECURITY'),
          const Panel(
            border: true,
            child: Column(
              children: [
                SettingRow(
                  'App Lock',
                  Icons.lock_outline,
                  flag: 'lock',
                  note:
                      'Use biometrics or your device passcode when opening Habit+',
                ),
                Divider(),
                SettingRow(
                  'Hide in app switcher',
                  Icons.visibility_outlined,
                  flag: 'hide',
                  note: 'Cover Habit+ when you leave the app',
                ),
              ],
            ),
          ),
          title('DATA SHARING'),
          const Panel(
            border: true,
            child: SettingRow(
              'Share usage analytics',
              Icons.bar_chart,
              flag: 'analytics',
              note: 'Helps improve the app',
            ),
          ),
          const SizedBox(height: 20),
          Text(
            context.model.online
                ? 'Your habits and notes are saved to your account.'
                : context.tr('No habit names or notes are ever sent'),
            style: font(14, color: Colors.black54),
          ),
          title('ACCOUNT'),
          ActionButton('Delete account', () => confirm(context), danger: true),
          const SizedBox(height: 20),
          Text(
            context.tr(
              context.model.online
                  ? 'App Lock also hides habit names in reminders. Analytics sharing is a saved preference only.'
                  : 'Demo only. Device security and analytics are not connected.',
            ),
            style: font(13, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}
