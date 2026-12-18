import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';
import 'package:habit_tracker_app/core/state/reminders.dart';
import 'package:habit_tracker_app/core/widgets/avatar.dart';
import 'package:habit_tracker_app/core/widgets/panel.dart';
import 'package:habit_tracker_app/features/data_export/export_screen.dart';
import 'package:habit_tracker_app/features/settings/languages_screen.dart';
import 'package:habit_tracker_app/features/settings/privacy_screen.dart';
import 'package:habit_tracker_app/features/settings/widgets/edit_profile_sheet.dart';
import 'package:habit_tracker_app/features/settings/widgets/setting_row.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool expanded = false;
  @override
  Widget build(BuildContext context) {
    final m = context.model, green = m.green, s = context.scale;
    Widget profile() => Column(
      children: [
        SizedBox(
          width: 112 * s,
          height: 68 * s,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Avatar(68 * s, photo: m.avatar),
              Positioned(
                right: 0,
                bottom: 0,
                child: IconButton(
                  tooltip: context.tr('Edit profile'),
                  onPressed: () => showEditProfile(context),
                  alignment: Alignment.bottomCenter,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 44,
                    height: 44,
                  ),
                  icon: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: green ? mint : violet,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.edit_rounded,
                      color: Colors.white,
                      size: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 12 * s),
        Text(
          m.displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: font(19 * s, weight: strong),
        ),
        const SizedBox(height: 6),
        Text(
          m.email ?? (green ? 'maya.lin@example.com' : 'phanOnin964@gmail.com'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: font(14 * s, color: Colors.black54),
        ),
      ],
    );
    return ListView(
      padding: EdgeInsets.fromLTRB(24 * s, 18 * s, 24 * s, 24),
      children: [
        Padding(
          padding: EdgeInsets.only(left: 7 * s),
          child: Text(
            context.tr('Settings'),
            style: font(24 * s, weight: strong),
          ),
        ),
        SizedBox(height: 20 * s),
        if (green)
          profile()
        else
          Container(
            padding: EdgeInsets.symmetric(vertical: 12 * s),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.black26, width: .7),
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x99ffffff), Colors.white],
              ),
            ),
            child: profile(),
          ),
        SizedBox(height: 16 * s),
        const SettingRow(
          'Daily Notifications',
          Icons.notifications_none,
          flag: 'notifications',
        ),
        if (m.online &&
            m.flags['notifications']! &&
            m.reminderStatus.message != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              children: [
                Text(context.tr(m.reminderStatus.message!), style: font(13)),
                if (m.reminderStatus != ReminderStatus.limited)
                  TextButton(
                    onPressed: () => context.saveChange(
                      () => m.syncReminders(
                        request: true,
                        precise: m.reminderStatus == ReminderStatus.approximate,
                      ),
                    ),
                    child: Text(
                      context.tr(
                        m.reminderStatus == ReminderStatus.approximate
                            ? 'Allow precise alarms'
                            : 'Check notification permission',
                      ),
                    ),
                  ),
              ],
            ),
          ),
        SettingRow(
          'Quiet Hours Mode',
          Icons.nightlight_outlined,
          flag: 'quiet',
          note: m.online ? 'Skip reminders from 10 PM to 7 AM' : null,
        ),
        SettingRow(
          'Water Intake Units',
          Icons.water_drop_outlined,
          subtitle: context.tr(['Litres(L)', 'fl oz', 'Cups'][m.unit]),
          tap: () => setState(() => expanded = !expanded),
        ),
        if (expanded)
          Panel(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('Choose your unit')),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (int i = 0; i < 3; i++)
                      Expanded(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor: i == m.unit
                                ? const Color(0xffd9d5f3)
                                : paper,
                            foregroundColor: Colors.black,
                          ),
                          onPressed: () {
                            context.saveChange(() => m.preference('unit', i));
                            setState(() => expanded = false);
                          },
                          child: Text(
                            context.tr(['Litres', 'fl oz', 'Cups'][i]),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        SettingRow(
          'Export My Data',
          Icons.download_outlined,
          tap: () => context.open(const ExportScreen()),
        ),
        SettingRow(
          'Privacy & Security',
          Icons.shield_outlined,
          tap: () => context.open(const PrivacyScreen()),
        ),
        SettingRow(
          'Languages',
          Icons.translate,
          tap: () => context.open(const LanguagesScreen()),
        ),
        if (m.online) ...[
          SettingRow(
            'Refresh from server',
            Icons.refresh,
            tap: () => context.saveChange(m.reload),
          ),
          SettingRow(
            'Log out',
            Icons.logout,
            tap: () => context.saveChange(() => m.signOut()),
          ),
        ],
        SizedBox(height: 6 * s),
        Center(
          child: Text(
            'Habit+',
            style: font(15 * s, color: green ? mint : violet),
          ),
        ),
        const SizedBox(height: 6),
        if (m.info case final info?)
          Center(
            child: Text(
              context.tr('Version {version} (Build {build})', {
                'version': info.version,
                'build': info.buildNumber,
              }),
              style: font(10 * s),
            ),
          ),
      ],
    );
  }
}
