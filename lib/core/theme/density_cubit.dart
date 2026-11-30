import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User-selectable UI density preference for tables, cards, and lists.
enum UiDensityMode {
  auto('auto'),
  comfortable('comfortable'),
  compact('compact');

  const UiDensityMode(this.storageKey);

  final String storageKey;

  static bool _isPointerFirst(TargetPlatform platform, {required bool isWeb}) {
    if (isWeb) return true;
    return platform == TargetPlatform.windows ||
        platform == TargetPlatform.macOS ||
        platform == TargetPlatform.linux;
  }

  /// Resolves the effective [VisualDensity] for [platform] and [isWeb].
  ///
  /// When [UiDensityMode.auto] is active, touch platforms (`Android` / `iOS`)
  /// default to `VisualDensity.standard` (48dp targets) while pointer-first
  /// platforms (`Windows` / `macOS` / `Linux` / `Web`) default to
  /// `VisualDensity.compact`.
  VisualDensity resolve({TargetPlatform? platform, bool isWeb = kIsWeb}) =>
      switch (this) {
        UiDensityMode.auto =>
          _isPointerFirst(platform ?? defaultTargetPlatform, isWeb: isWeb)
              ? VisualDensity.compact
              : VisualDensity.standard,
        UiDensityMode.comfortable => VisualDensity.standard,
        UiDensityMode.compact => VisualDensity.compact,
      };

  VisualDensity get visualDensity => resolve();

  static UiDensityMode fromStorageKey(String? raw) {
    if (raw == compact.storageKey) return compact;
    if (raw == comfortable.storageKey) return comfortable;
    return auto;
  }
}

@immutable
final class DensityState {
  const DensityState({required this.mode});

  final UiDensityMode mode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is DensityState && other.mode == mode;

  @override
  int get hashCode => mode.hashCode;
}

@lazySingleton
final class DensityCubit extends Cubit<DensityState> {
  DensityCubit(this._prefs)
    : super(
        DensityState(
          mode: UiDensityMode.fromStorageKey(_prefs.getString(_prefsKey)),
        ),
      );

  static const String _prefsKey = 'stitchflow_ui_density_v1';

  final SharedPreferences _prefs;

  Future<void> setMode(UiDensityMode mode) async {
    if (state.mode == mode) return;
    emit(DensityState(mode: mode));
    await _prefs.setString(_prefsKey, mode.storageKey);
  }
}
