import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import 'package:habit_tracker_app/core/api/habit_api.dart';

class DeviceAuth {
  final _auth = LocalAuthentication();

  Future<void> verify(String reason) async {
    const setup = ApiError(
      'Set a screen lock or passcode in device settings first.',
    );
    try {
      if (!await _auth.isDeviceSupported()) throw setup;
      if (!await _auth.authenticate(localizedReason: reason)) {
        throw const ApiError('Authentication cancelled. Try again.');
      }
    } on LocalAuthException catch (error) {
      throw switch (error.code) {
        LocalAuthExceptionCode.noCredentialsSet => setup,
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled => const ApiError(
          'Authentication cancelled. Try again.',
        ),
        _ => const ApiError(
          'Could not verify your identity. Try your device passcode or try again later.',
        ),
      };
    } on PlatformException {
      throw setup;
    }
  }
}
