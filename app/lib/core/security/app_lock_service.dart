import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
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
  static const _hashPrefix = 'sha256\$';

  final LocalAuthentication _localAuth = LocalAuthentication();

  @override
  SecurityState build() {
    _load();
    return const SecurityState();
  }

  /// Hashes [pin] using a random 16-byte (32-hex) salt and SHA-256.
  @visibleForTesting
  static String hashPin(String pin, {String? saltHex}) {
    final salt = saltHex ?? _generateSaltHex();
    final digest = sha256.convert(utf8.encode('$salt:${pin.trim()}')).toString();
    return '$_hashPrefix$salt\$$digest';
  }

  /// Verifies [input] against either a salted `sha256$<salt>$<digest>` record
  /// or a legacy plaintext PIN record.
  @visibleForTesting
  static bool matchesStoredPin(String input, String stored) {
    final trimmedInput = input.trim();
    if (stored.startsWith(_hashPrefix)) {
      final parts = stored.split('\$');
      if (parts.length != 3) return false;
      final salt = parts[1];
      final expectedHex = parts[2];
      final actualHex =
          sha256.convert(utf8.encode('$salt:$trimmedInput')).toString();
      return _constantTimeEquals(actualHex, expectedHex);
    }
    return _constantTimeEquals(trimmedInput, stored.trim());
  }

  static String _generateSaltHex() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_kLockEnabled) ?? false;
    var pin = prefs.getString(_kPin);
    if (pin != null && pin.isNotEmpty && !pin.startsWith(_hashPrefix)) {
      pin = hashPin(pin);
      await prefs.setString(_kPin, pin);
    }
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
    String? storedPin = state.pinCode;
    if (pin != null && pin.trim().isNotEmpty) {
      storedPin = hashPin(pin);
      await prefs.setString(_kPin, storedPin);
    }
    state = state.copyWith(
      lockEnabled: enabled,
      pinCode: storedPin,
      isLocked: false,
    );
  }

  bool verifyPin(String input) {
    final stored = state.pinCode;
    if (stored == null || stored.isEmpty) return true;
    if (matchesStoredPin(input, stored)) {
      if (!stored.startsWith(_hashPrefix)) {
        final migrated = hashPin(input);
        state = state.copyWith(pinCode: migrated, isLocked: false);
        SharedPreferences.getInstance().then((prefs) {
          prefs.setString(_kPin, migrated);
        });
      } else {
        state = state.copyWith(isLocked: false);
      }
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
