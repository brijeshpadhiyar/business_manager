import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Platform-gated tactile haptic helper for Android & iOS shop-floor speed.
///
/// Silently no-ops on Desktop, Web, and headless test runners.
abstract final class AppHaptics {
  static bool get _isSupported {
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    if (bindingName.contains('Test')) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  static void selection() {
    if (!_isSupported) return;
    HapticFeedback.selectionClick();
  }

  static void lightImpact() {
    if (!_isSupported) return;
    HapticFeedback.lightImpact();
  }

  static void confirm() {
    if (!_isSupported) return;
    HapticFeedback.mediumImpact();
  }
}
