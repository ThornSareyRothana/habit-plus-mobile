import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'package:habit_tracker_app/core/theme/app_theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.next, this.loading = false});
  final Widget next;
  final bool loading;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController animation;
  @override
  void initState() {
    super.initState();
    animation = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.loading ? 1100 : 1950),
    );
    animation.forward().whenComplete(() {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, _, _) => widget.next,
            transitionsBuilder: (_, a, _, child) =>
                FadeTransition(opacity: a, child: child),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.black,
    child: AnimatedBuilder(
      animation: animation,
      builder: (_, _) {
        final t = animation.value;
        final motion = Curves.easeInOut.transform(
          ((t - .35) / .65).clamp(0, 1),
        );
        return Stack(
          alignment: Alignment.center,
          children: [
            if (widget.loading)
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [violet, Color(0xff302975)],
                      stops: [.32, .91],
                    ),
                  ),
                ),
              )
            else
              Transform.translate(
                offset: Offset(0, MediaQuery.sizeOf(context).height * motion),
                child: Transform.rotate(
                  angle: motion * math.pi * .75,
                  child: Container(
                    width: 132 + 450 * motion,
                    height: 132 + 450 * motion,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xff2c2872), Color(0xff5d52da)],
                      ),
                    ),
                  ),
                ),
              ),
            Opacity(
              opacity: widget.loading ? 1 : ((t - .16) * 6).clamp(0, 1),
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  color: violet,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Center(
                  child: FaIcon(
                    FontAwesomeIcons.fireFlameCurved,
                    color: Color(0xffffde66),
                    size: 72,
                  ),
                ),
              ),
            ),
            if (widget.loading)
              Transform.rotate(
                angle: t * math.pi * 3,
                child: const SizedBox.square(
                  dimension: 154,
                  child: CircularProgressIndicator(
                    value: .29,
                    color: Color(0xff322b79),
                    strokeWidth: 8,
                    strokeCap: StrokeCap.round,
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}
