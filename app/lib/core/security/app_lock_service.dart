import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SecurityState {
  const SecurityState({
    this.lockEnabled = false,
    this.pinCode,
    this.isLocked = false,
    this.privacyMasked = false,
    this.biometricsAvailable = false,
  });

  final bool lockEnabled;
  final String? pinCode;
  final bool isLocked;
  final bool privacyMasked;
  final bool biometricsAvailable;

  SecurityState copyWith({
    bool? lockEnabled,
    String? pinCode,
    bool? isLocked,
    bool? privacyMasked,
    bool? biometricsAvailable,
  }) {
    return SecurityState(
      lockEnabled: lockEnabled ?? this.lockEnabled,
      pinCode: pinCode ?? this.pinCode,
      isLocked: isLocked ?? this.isLocked,
      privacyMasked: privacyMasked ?? this.privacyMasked,
      biometricsAvailable: biometricsAvailable ?? this.biometricsAvailable,
    );
  }
}

class SecurityController extends Notifier<SecurityState> {
  static const _kLockEnabled = 'security_lock_enabled';
  static const _kPin = 'security_pin';
  static const _kPrivacyMask = 'security_privacy_masked';

  final LocalAuthentication _localAuth = LocalAuthentication();

  @override
  SecurityState build() {
    _load();
    return const SecurityState();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_kLockEnabled) ?? false;
    final pin = prefs.getString(_kPin);
    final masked = prefs.getBool(_kPrivacyMask) ?? false;
    var bio = false;
    if (!kIsWeb) {
      try {
        bio = await _localAuth.canCheckBiometrics ||
            await _localAuth.isDeviceSupported();
      } catch (_) {}
    }
    state = SecurityState(
      lockEnabled: enabled,
      pinCode: pin,
      isLocked: enabled && ((pin != null && pin.isNotEmpty) || bio),
      privacyMasked: masked,
      biometricsAvailable: bio,
    );
  }

  Future<void> togglePrivacyMask() async {
    final next = !state.privacyMasked;
    state = state.copyWith(privacyMasked: next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPrivacyMask, next);
  }

  Future<void> setLock({required bool enabled, String? pin}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kLockEnabled, enabled);
    if (pin != null && pin.isNotEmpty) {
      await prefs.setString(_kPin, pin);
    }
    state = state.copyWith(
      lockEnabled: enabled,
      pinCode: pin ?? state.pinCode,
      isLocked: false,
    );
  }

  bool verifyPin(String input) {
    if (state.pinCode == null || state.pinCode!.isEmpty) return true;
    if (input.trim() == state.pinCode) {
      state = state.copyWith(isLocked: false);
      return true;
    }
    return false;
  }

  Future<bool> authenticateWithBiometrics(String reason) async {
    try {
      final ok = await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
      );
      if (ok) {
        state = state.copyWith(isLocked: false);
      }
      return ok;
    } catch (_) {
      return false;
    }
  }

  void lockNow() {
    if (state.lockEnabled) {
      state = state.copyWith(isLocked: true);
    }
  }
}

final securityControllerProvider =
    NotifierProvider<SecurityController, SecurityState>(
  SecurityController.new,
);
