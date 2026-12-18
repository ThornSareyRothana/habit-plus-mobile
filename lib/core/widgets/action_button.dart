import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';

class ActionButton extends StatelessWidget {
  const ActionButton(
    this.label,
    this.onTap, {
    super.key,
    this.secondary = false,
    this.danger = false,
  });
  final String label;
  final VoidCallback? onTap;
  final bool secondary, danger;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 60 * context.scale,
    child: FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(17),
          side: secondary ? const BorderSide(color: line) : BorderSide.none,
        ),
        backgroundColor: danger
            ? const Color(0xffffe7e7)
            : secondary
            ? Colors.white
            : context.model.green
            ? mint
            : violet,
        foregroundColor: danger
            ? const Color(0xffc2251e)
            : secondary
            ? Colors.black
            : Colors.white,
      ),
      child: FittedBox(
        child: Text(
          context.tr(label),
          style: const TextStyle(fontWeight: bold, fontSize: 18),
        ),
      ),
    ),
  );
}
