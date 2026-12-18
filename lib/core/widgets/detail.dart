import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';
import 'package:habit_tracker_app/core/widgets/backdrop.dart';

class Detail extends StatelessWidget {
  const Detail(this.title, this.child, {super.key});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Backdrop(
      soft: true,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 20, 6),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xfff2f6f5),
                    ),
                    icon: const Icon(Icons.chevron_left, color: Colors.black),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      context.tr(title),
                      style: font(
                        24,
                        weight: bold,
                        color: context.model.green ? mint : Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: child,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
