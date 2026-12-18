import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/theme/app_theme.dart';

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.radius = 14,
    this.border = false,
    this.padding = EdgeInsets.zero,
    this.color = Colors.white,
  });
  final Widget child;
  final double radius;
  final bool border;
  final EdgeInsetsGeometry padding;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: border ? Border.all(color: line, width: .8) : null,
    ),
    child: Material(type: MaterialType.transparency, child: child),
  );
}
