import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';
import 'package:habit_tracker_app/core/widgets/panel.dart';

class SettingRow extends StatelessWidget {
  const SettingRow(
    this.label,
    this.icon, {
    super.key,
    this.flag,
    this.tap,
    this.subtitle,
    this.note,
  });
  final String label;
  final IconData icon;
  final String? flag, subtitle, note;
  final VoidCallback? tap;
  @override
  Widget build(BuildContext context) {
    final s = context.scale, m = context.model;
    final color = m.green ? mint : violet;
    Future<void> change(bool v) async {
      if (flag == null) {
        tap?.call();
        return;
      }
      if (!await context.saveChange(() => m.preference(flag!, v)) ||
          !context.mounted) {
        return;
      }
      if (v && (!m.online || flag == 'analytics')) {
        context.message('Preference saved. Device services are not connected.');
      }
    }

    return Padding(
      padding: EdgeInsets.only(bottom: note == null ? 16 * s : 0),
      child: Panel(
        border: note == null,
        radius: 16,
        child: ListTile(
          onTap: () => change(!(m.flags[flag] ?? false)),
          contentPadding: EdgeInsets.symmetric(horizontal: 12 * s),
          minTileHeight: 60 * s,
          leading: Container(
            width: 34 * s,
            height: 36 * s,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .19),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(icon, color: color, size: 18 * s),
          ),
          title: Text(context.tr(label), style: font(15 * s, weight: strong)),
          subtitle: note == null
              ? null
              : Text(
                  context.tr(note!),
                  style: font(13 * s, color: Colors.black54),
                ),
          trailing: flag != null
              ? Transform.scale(
                  scale: .78,
                  child: Switch.adaptive(
                    value: m.flags[flag]!,
                    onChanged: change,
                    activeTrackColor: color,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (subtitle != null)
                      Text(subtitle!, style: font(12 * s, color: color)),
                    const Icon(Icons.chevron_right, size: 18),
                  ],
                ),
        ),
      ),
    );
  }
}
