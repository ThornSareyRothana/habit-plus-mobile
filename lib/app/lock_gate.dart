import 'dart:async';

import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/api/habit_api.dart';
import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/state/tracker.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';

/// Covers the navigator itself so dialogs and detail pages are protected too.
class LockGate extends StatefulWidget {
  const LockGate({super.key, required this.child});
  final Widget child;

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  late Tracker model;
  bool _away = false;
  bool _paused = false;
  bool _busy = false;
  bool _refreshAfterUnlock = false;
  bool _wasLocked = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _away = WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    model = context.model;
    if (model.locked && !_wasLocked) _promptAfterFrame();
    _wasLocked = model.locked;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _promptAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && model.locked && !_away && !_busy && _error == null) {
        _unlock();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!model.online) return;
    final resumed = state == AppLifecycleState.resumed;
    if (_away != !resumed) setState(() => _away = !resumed);
    // Biometric prompts can make the app inactive without backgrounding it.
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _paused = true;
      FocusManager.instance.primaryFocus?.unfocus();
      model.lock();
    }
    if (resumed) {
      model.refresh();
      if (_paused) {
        _refreshAfterUnlock = model.locked;
        if (!model.locked) unawaited(model.refreshFromServer());
      }
      _paused = false;
      if (model.locked) _promptAfterFrame();
    }
  }

  Future<void> _unlock() async {
    if (_busy || !model.locked) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await model.unlock();
      if (_paused) {
        model.lock();
      } else if (_refreshAfterUnlock) {
        _refreshAfterUnlock = false;
        unawaited(model.refreshFromServer());
      }
    } on ApiError catch (error) {
      _error = error.message;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logOut() async {
    if (_busy || !model.locked) return;
    setState(() => _busy = true);
    try {
      await model.perform(() => model.signOut());
    } on ApiError catch (error) {
      _error = error.message;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cover =
        model.locked ||
        (model.online &&
            _away &&
            (model.flags['hide']! || model.flags['lock']!));
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: cover,
          child: Offstage(offstage: cover, child: widget.child),
        ),
        if (cover)
          Material(
            color: paper,
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 56,
                        color: violet,
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Habit+',
                        style: font(30, weight: bold, color: ink),
                      ),
                      if (model.locked && !_away) ...[
                        const SizedBox(height: 12),
                        Text(
                          context.tr(
                            _error ?? 'Verify your identity to continue.',
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: _busy ? null : _unlock,
                          icon: const Icon(Icons.fingerprint),
                          label: Text(
                            context.tr(_busy ? 'Verifying…' : 'Unlock Habit+'),
                          ),
                        ),
                        TextButton(
                          onPressed: _busy ? null : _logOut,
                          child: Text(context.tr('Log out')),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
