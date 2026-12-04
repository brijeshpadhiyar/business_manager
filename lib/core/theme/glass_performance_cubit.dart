import 'dart:io' show Platform;

import 'package:business_manager/core/theme/theme_state.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the user picked in Settings → Appearance → Glass quality.
enum AppGlassPerformance {
  /// The app chooses from the device and lowers it if frames are missed.
  auto('auto'),
  high('high'),
  balanced('balanced'),
  performance('performance');

  const AppGlassPerformance(this.storageKey);

  final String storageKey;

  static AppGlassPerformance fromStorageKey(String? raw) {
    return AppGlassPerformance.values.firstWhere(
      (value) => value.storageKey == raw,
      orElse: () => AppGlassPerformance.auto,
    );
  }
}

/// How much glass work the GPU does. Ordered from most to least work.
enum AppGlassTier {
  /// Full blur on chrome and hero cards; Liquid shader on cards, chrome and
  /// controls.
  high('high'),

  /// Lighter blur on chrome only; hero cards use the frosted fill; Liquid
  /// shader on chrome and overlays only.
  balanced('balanced'),

  /// No blur and no shader: frosted fills, rims and the static canvas only.
  performance('performance');

  const AppGlassTier(this.storageKey);

  final String storageKey;

  AppGlassTier get lower => switch (this) {
    AppGlassTier.high => AppGlassTier.balanced,
    AppGlassTier.balanced => AppGlassTier.performance,
    AppGlassTier.performance => AppGlassTier.performance,
  };

  static AppGlassTier? fromStorageKey(String? raw) {
    for (final value in AppGlassTier.values) {
      if (value.storageKey == raw) return value;
    }
    return null;
  }
}

@immutable
final class GlassPerformanceState {
  const GlassPerformanceState({
    required this.preference,
    required this.autoTier,
  });

  final AppGlassPerformance preference;

  /// The tier [AppGlassPerformance.auto] currently uses.
  final AppGlassTier autoTier;

  AppGlassTier get effectiveTier => switch (preference) {
    AppGlassPerformance.auto => autoTier,
    AppGlassPerformance.high => AppGlassTier.high,
    AppGlassPerformance.balanced => AppGlassTier.balanced,
    AppGlassPerformance.performance => AppGlassTier.performance,
  };

  /// Effective tier for [style]. When Liquid Glass is enabled, `Auto` runs at
  /// high resolution ([AppGlassTier.high]) across compatible systems unless the
  /// user explicitly selects Balanced or Performance.
  AppGlassTier effectiveTierFor(AppSurfaceStyle style) {
    if (style == AppSurfaceStyle.liquidAurora &&
        preference == AppGlassPerformance.auto) {
      return AppGlassTier.high;
    }
    return effectiveTier;
  }

  GlassPerformanceState copyWith({
    AppGlassPerformance? preference,
    AppGlassTier? autoTier,
  }) => GlassPerformanceState(
    preference: preference ?? this.preference,
    autoTier: autoTier ?? this.autoTier,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GlassPerformanceState &&
          other.preference == preference &&
          other.autoTier == autoTier;

  @override
  int get hashCode => Object.hash(preference, autoTier);
}

/// Stores the glass quality choice and the tier Auto has settled on.
///
/// Auto starts from a device check ([initialAutoTier]) and only ever moves
/// down, when [GlassFrameMonitor] reports missed frames. The lowered tier is
/// saved, so the next launch starts there.
final class GlassPerformanceCubit extends Cubit<GlassPerformanceState> {
  GlassPerformanceCubit(this._prefs, {AppGlassTier? deviceTier})
    : super(
        GlassPerformanceState(
          preference: AppGlassPerformance.fromStorageKey(
            _prefs.getString(_preferenceKey),
          ),
          autoTier:
              AppGlassTier.fromStorageKey(_prefs.getString(_autoTierKey)) ??
              deviceTier ??
              initialAutoTier(),
        ),
      );

  static const String _preferenceKey = 'app_glass_performance';
  static const String _autoTierKey = 'app_glass_auto_tier';

  final SharedPreferences _prefs;

  /// Starting tier for Auto, from what the device can cheaply tell us.
  /// - Web: blur is expensive in browsers → Balanced.
  /// - Android with fewer than 6 CPU cores (budget phones) → Balanced.
  /// - Everything else → High; the frame monitor lowers it if needed.
  static AppGlassTier initialAutoTier() {
    if (kIsWeb) return AppGlassTier.balanced;
    if (defaultTargetPlatform == TargetPlatform.android &&
        Platform.numberOfProcessors < 6) {
      return AppGlassTier.balanced;
    }
    return AppGlassTier.high;
  }

  Future<void> setPreference(AppGlassPerformance preference) async {
    await _prefs.setString(_preferenceKey, preference.storageKey);
    emit(state.copyWith(preference: preference));
  }

  /// Called when frames keep missing the budget while Auto is active.
  /// Returns `true` when the tier went down.
  Future<bool> lowerAutoTier() async {
    if (state.preference != AppGlassPerformance.auto) return false;
    final next = state.autoTier.lower;
    if (next == state.autoTier) return false;
    await _prefs.setString(_autoTierKey, next.storageKey);
    emit(state.copyWith(autoTier: next));
    return true;
  }
}

/// Hands the effective [AppGlassTier] to every glass widget below it.
/// `AppGlassQuality.resolve` reads it; without a scope (widget tests) the
/// tier is [AppGlassTier.high].
final class AppGlassTierScope extends InheritedWidget {
  const AppGlassTierScope({
    super.key,
    required this.tier,
    required super.child,
  });

  final AppGlassTier tier;

  static AppGlassTier of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppGlassTierScope>()?.tier ??
      AppGlassTier.high;

  @override
  bool updateShouldNotify(AppGlassTierScope oldWidget) =>
      tier != oldWidget.tier;
}
