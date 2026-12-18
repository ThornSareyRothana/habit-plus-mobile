import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'package:habit_tracker_app/app/routes.dart';
import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';
import 'package:habit_tracker_app/core/widgets/backdrop.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool register = false;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && context.model.online && context.model.sessionEpoch == 0) {
        authenticate(restore: true);
      }
    });
  }

  Future<void> authenticate({bool restore = false}) async {
    if (busy) return;
    setState(() => busy = true);
    final model = context.model;
    final api = model.api!;
    var signedIn = false;
    final success = await context.saveChange(() async {
      if (restore) {
        if (!await api.restore()) return;
      } else {
        await api.authenticate(
          inputs[0].text,
          inputs[1].text,
          register: register,
        );
      }
      await model.reload();
      signedIn = true;
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (success && signedIn) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.loading);
    }
  }

  final inputs = List.generate(3, (_) => TextEditingController());
  @override
  void dispose() {
    for (final input in inputs) {
      input.dispose();
    }
    super.dispose();
  }

  void submit() {
    final filled = inputs.take(register ? 3 : 2).map((e) => e.text).toList();
    if (busy) return;
    if ((context.model.online || filled.any((e) => e.isNotEmpty)) &&
        filled.any((e) => e.trim().isEmpty)) {
      context.message(
        context.model.online
            ? 'Enter your email and password.'
            : 'Complete the form or leave it blank for the demo.',
      );
      return;
    }
    if (register && filled[1] != filled[2]) {
      context.message('Passwords do not match.');
      return;
    }
    FocusScope.of(context).unfocus();
    if (context.model.online) {
      authenticate();
      return;
    }
    Navigator.of(context).pushReplacementNamed(AppRoutes.loading);
  }

  @override
  Widget build(BuildContext context) {
    final online = context.model.online;
    final s = context.scale;
    final h = 66 * s;
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Backdrop(
        white: true,
        child: LayoutBuilder(
          builder: (_, box) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                32 * s,
                0,
                32 * s,
                MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      SizedBox(
                        height: math.max(top + 12, box.maxHeight * .102),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Habit',
                            style: font(
                              48 * s,
                              color: Colors.white,
                              weight: strong,
                            ),
                          ),
                          Icon(
                            Icons.add_rounded,
                            size: 50 * s,
                            color: const Color(0xff518939),
                          ),
                        ],
                      ),
                      Text(
                        context.tr('build streaks - stay on track'),
                        style: font(
                          16 * s,
                          color: Colors.white,
                          weight: strong,
                        ),
                      ),
                      SizedBox(height: box.maxHeight * .122),
                      Container(
                        height: h,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(h),
                          border: Border.all(color: violet, width: 1.5),
                        ),
                        child: Row(
                          children: [
                            for (final isReg in [false, true])
                              Expanded(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    if (busy) return;
                                    FocusScope.of(context).unfocus();
                                    setState(() {
                                      register = isReg;
                                      inputs[2].clear();
                                    });
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 190),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: register == isReg
                                          ? violet
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(h),
                                    ),
                                    child: Text(
                                      context.tr(isReg ? 'Register' : 'Login'),
                                      style: font(20 * s, weight: strong),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      for (var i = 0; i < (register ? 3 : 2); i++) ...[
                        SizedBox(height: 30 * s),
                        SizedBox(
                          height: h,
                          child: TextField(
                            controller: inputs[i],
                            enabled: !busy,
                            keyboardType: i == 0
                                ? TextInputType.emailAddress
                                : TextInputType.visiblePassword,
                            obscureText: i != 0,
                            enableSuggestions: i == 0,
                            autocorrect: false,
                            style: font(20 * s),
                            scrollPadding: EdgeInsets.only(
                              bottom:
                                  MediaQuery.viewInsetsOf(context).bottom + 18,
                            ),
                            textInputAction: i == (register ? 2 : 1)
                                ? TextInputAction.done
                                : TextInputAction.next,
                            onSubmitted: (_) {
                              if (i == (register ? 2 : 1)) submit();
                            },
                            decoration: InputDecoration(
                              hintText: context.tr(
                                [
                                  online ? 'Email' : 'Username or Email',
                                  'Password',
                                  'Confirm Password',
                                ][i],
                              ),
                              hintStyle: font(
                                20 * s,
                                color: const Color(0xffbfbfbf),
                              ),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 24 * s,
                                vertical: 20 * s,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(h),
                                borderSide: const BorderSide(
                                  color: violet,
                                  width: 1.5,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(h),
                                borderSide: const BorderSide(
                                  color: ink,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                      SizedBox(height: 30 * s),
                      SizedBox(
                        width: 188 * s,
                        height: h,
                        child: FilledButton(
                          onPressed: busy ? null : submit,
                          child: busy
                              ? const CircularProgressIndicator()
                              : Text(
                                  context.tr(register ? 'Register' : 'Login'),
                                  style: font(
                                    20 * s,
                                    color: const Color(0xff302876),
                                    weight: strong,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (online)
                        Text(
                          context.tr(
                            register
                                ? 'Use at least 8 characters for your password.'
                                : 'Sign in with your Habit+ email.',
                          ),
                          textAlign: TextAlign.center,
                          style: font(14, color: Colors.black54),
                        )
                      else ...[
                        Text(
                          context.tr('OR'),
                          style: font(14, color: Colors.grey, weight: strong),
                        ),
                        const Spacer(),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (final (id, icon, color) in [
                              (
                                'Instagram',
                                FontAwesomeIcons.instagram,
                                0xffe34e62,
                              ),
                              (
                                'Facebook',
                                FontAwesomeIcons.facebook,
                                0xff3978ea,
                              ),
                              ('Twitter', FontAwesomeIcons.twitter, 0xff4fa6ed),
                              ('Google', FontAwesomeIcons.google, 0xffdb4537),
                            ])
                              IconButton(
                                tooltip: id,
                                onPressed: submit,
                                icon: id == 'Google'
                                    ? ShaderMask(
                                        blendMode: BlendMode.srcIn,
                                        shaderCallback: (bounds) =>
                                            const SweepGradient(
                                              colors: [
                                                Color(0xff4285f4),
                                                Color(0xff4285f4),
                                                Color(0xff34a853),
                                                Color(0xff34a853),
                                                Color(0xfffbbc05),
                                                Color(0xfffbbc05),
                                                Color(0xffea4335),
                                                Color(0xffea4335),
                                                Color(0xff4285f4),
                                              ],
                                              stops: [
                                                0,
                                                .125,
                                                .125,
                                                .40,
                                                .40,
                                                .58,
                                                .58,
                                                .88,
                                                .88,
                                              ],
                                            ).createShader(bounds),
                                        child: FaIcon(icon, size: 36 * s),
                                      )
                                    : Container(
                                        width: 38 * s,
                                        height: 38 * s,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: id == "Facebook"
                                              ? Colors.white
                                              : Color(color),
                                          gradient: id == 'Instagram'
                                              ? const LinearGradient(
                                                  begin: Alignment.bottomLeft,
                                                  end: Alignment.topRight,
                                                  colors: [
                                                    Color(0xffffd554),
                                                    Color(0xfff34a32),
                                                    Color(0xffb71aa4),
                                                    Color(0xff5357ca),
                                                  ],
                                                )
                                              : null,
                                        ),
                                        child: id == "Facebook"
                                            ? FaIcon(
                                                icon,
                                                size: 38 * s,
                                                color: Color(color),
                                              )
                                            : FaIcon(
                                                icon,
                                                size:
                                                    (id == "Instagram"
                                                        ? 27
                                                        : 21) *
                                                    s,
                                                color: Colors.white,
                                              ),
                                      ),
                              ),
                          ],
                        ),
                      ],
                      SizedBox(height: 42 * s),
                      TextButton(
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => online
                              ? AlertDialog(
                                  title: Text(context.tr('Your Habit+ data')),
                                  content: Text(
                                    context.tr(
                                      'Your account, habits, notes, check-ins, profile and settings are stored on the Habit+ server. A sign-in token is saved securely on this device. You can export your data or delete your account from Profile.',
                                    ),
                                  ),
                                )
                              : AlertDialog(
                                  title: Text(context.tr('Habit+ demo')),
                                  content: Text(
                                    context.tr(
                                      'Sign-in is simulated. No passwords are saved. Habits and settings stay on this device unless you export them.',
                                    ),
                                  ),
                                ),
                        ),
                        child: Text(
                          context.tr(
                            online
                                ? 'How your data is stored'
                                : 'About the demo',
                          ),
                          style: font(14 * s, weight: strong),
                        ),
                      ),
                      SizedBox(
                        height: math.max(
                          10,
                          MediaQuery.paddingOf(context).bottom - 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
