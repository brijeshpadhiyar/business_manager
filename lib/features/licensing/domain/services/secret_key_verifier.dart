import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Pure-Dart constant-time verifier for the admin Secret Key used to extend
/// an expired or active free trial offline or online.
///
/// The raw secret key is NEVER stored in source code: builds supply only its
/// salted SHA-256 hex digest (`TRIAL_EXTEND_KEY_HASH`) and salt
/// (`TRIAL_EXTEND_KEY_SALT`) via `--dart-define-from-file`.
final class SecretKeyVerifier {
  const SecretKeyVerifier({
    required this.salt,
    required this.expectedHashHex,
  });

  final String salt;
  final String expectedHashHex;

  bool get isConfigured =>
      salt.trim().isNotEmpty && expectedHashHex.trim().length == 64;

  static String computeSaltedHashHex({
    required String salt,
    required String rawKey,
  }) {
    final normalized = '$salt:${rawKey.trim()}';
    return sha256.convert(utf8.encode(normalized)).toString();
  }

  /// Verifies [candidateKey] using constant-time byte comparison to prevent
  /// timing side-channels.
  bool verify(String candidateKey) {
    if (!isConfigured) return false;
    final trimmed = candidateKey.trim();
    if (trimmed.isEmpty) return false;

    final actual = computeSaltedHashHex(salt: salt, rawKey: trimmed);
    final expected = expectedHashHex.trim().toLowerCase();
    if (actual.length != expected.length) return false;

    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expected.codeUnitAt(i);
    }
    return diff == 0;
  }
}
