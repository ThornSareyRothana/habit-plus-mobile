import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';

class Backdrop extends StatelessWidget {
  const Backdrop({
    super.key,
    required this.child,
    this.soft = false,
    this.white = false,
  });
  final Widget child;
  final bool soft, white;
  @override
  Widget build(BuildContext context) {
    final end = white ? Colors.white : paper;
    return Container(
      decoration: BoxDecoration(
        color: end,
        gradient: context.model.green
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: soft
                    ? [violet, const Color(0xffc6c3ef), end, end]
                    : [violet, violet, const Color(0xff5851af), end, end],
                stops: soft ? [0, .10, .30, 1] : [0, .087, .135, .28, 1],
              ),
      ),
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: child,
      ),
    );
  }
}
