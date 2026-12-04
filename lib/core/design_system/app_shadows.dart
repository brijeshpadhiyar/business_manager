import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:material_ui/material_ui.dart';

/// Soft, multi-layer optical elevation tokens calibrated across Light and Dark
/// themes for both **Modern Frosted Glass** and **Liquid Glass**.
///
/// Light mode pairs a crisp Slate 900 contact shadow with a wide ambient wash.
/// Dark mode pairs cool Slate 950 (`0xFF020617`) ambient separation with
/// luminous hairline rims, while `g1455`'s root `ShadowFilter` keeps captured
/// glass refractions completely crisp without shadow smearing.
@immutable
final class AppShadows {
  const AppShadows._({
    required this.xs,
    required this.sm,
    required this.md,
    required this.lg,
    required this.xl,
    required this.focus,
    required this.brandGlow,
    required this.isDark,
  });

  /// Chips, inputs, pills, and compact controls.
  final List<BoxShadow> xs;

  /// Resting cards, list rows, and table containers.
  final List<BoxShadow> sm;

  /// Focal/hero cards, navigation capsules, side rails, and sticky bars.
  final List<BoxShadow> md;

  /// Popups, bottom sheets, menus, and floating action buttons.
  final List<BoxShadow> lg;

  /// Modal dialogs, search palettes, and spotlight overlays.
  final List<BoxShadow> xl;

  /// Keyboard focus ring (3px Indigo halo).
  final List<BoxShadow> focus;

  /// Coloured glow for primary CTAs and focal highlights.
  final List<BoxShadow> brandGlow;

  final bool isDark;

  static AppShadows of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  static AppShadows forBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  /// Calibrated elevation for interactive controls, pills, and chips.
  List<BoxShadow> surfaceControl(AppSurfaceStyle style) => xs;

  /// Calibrated elevation for cards across both glass themes.
  List<BoxShadow> surfaceCard(
    AppSurfaceStyle style, {
    bool elevated = false,
    bool isScrollable = false,
  }) => elevated ? md : sm;

  /// Calibrated elevation for floating or docked navigation chrome.
  List<BoxShadow> surfaceChrome(
    AppSurfaceStyle style, {
    bool floating = true,
  }) => floating ? md : xs;

  /// Calibrated elevation for lifted overlays (dialogs, sheets, menus, toasts).
  List<BoxShadow> surfaceOverlay(AppSurfaceStyle style) => xl;

  static List<BoxShadow> _pair(
    Color ink, {
    required Offset o1,
    required double b1,
    double s1 = 0,
    required double a1,
    required Offset o2,
    required double b2,
    double s2 = 0,
    required double a2,
  }) => [
    BoxShadow(
      color: ink.withValues(alpha: a1.clamp(0.0, 1.0)),
      offset: o1,
      blurRadius: b1,
      spreadRadius: s1,
    ),
    BoxShadow(
      color: ink.withValues(alpha: a2.clamp(0.0, 1.0)),
      offset: o2,
      blurRadius: b2,
      spreadRadius: s2,
    ),
  ];

  static final AppShadows light = AppShadows._(
    isDark: false,
    xs: [
      BoxShadow(
        color: AppColors.shadowInk.withValues(alpha: 0.055),
        offset: const Offset(0, 1),
        blurRadius: 3,
      ),
    ],
    sm: _pair(
      AppColors.shadowInk,
      o1: const Offset(0, 2),
      b1: 5,
      a1: 0.07,
      o2: const Offset(0, 1),
      b2: 2,
      s2: -1,
      a2: 0.05,
    ),
    md: _pair(
      AppColors.shadowInk,
      o1: const Offset(0, 6),
      b1: 12,
      s1: -1,
      a1: 0.09,
      o2: const Offset(0, 2),
      b2: 4,
      s2: -2,
      a2: 0.055,
    ),
    lg: _pair(
      AppColors.shadowInk,
      o1: const Offset(0, 12),
      b1: 22,
      s1: -3,
      a1: 0.11,
      o2: const Offset(0, 4),
      b2: 8,
      s2: -4,
      a2: 0.07,
    ),
    xl: _pair(
      AppColors.shadowInk,
      o1: const Offset(0, 20),
      b1: 32,
      s1: -6,
      a1: 0.13,
      o2: const Offset(0, 8),
      b2: 14,
      s2: -6,
      a2: 0.08,
    ),
    focus: [
      BoxShadow(
        color: AppColors.indigo500.withValues(alpha: 0.35),
        spreadRadius: 3,
      ),
    ],
    brandGlow: [
      BoxShadow(
        color: AppColors.indigo600.withValues(alpha: 0.24),
        offset: const Offset(0, 8),
        blurRadius: 22,
      ),
    ],
  );

  static const Color _darkInk = Color(0xFF020617);

  static final AppShadows dark = AppShadows._(
    isDark: true,
    xs: [
      BoxShadow(
        color: _darkInk.withValues(alpha: 0.22),
        offset: const Offset(0, 1),
        blurRadius: 3,
      ),
    ],
    sm: _pair(
      _darkInk,
      o1: const Offset(0, 2),
      b1: 6,
      s1: -1,
      a1: 0.26,
      o2: const Offset(0, 1),
      b2: 3,
      a2: 0.16,
    ),
    md: _pair(
      _darkInk,
      o1: const Offset(0, 6),
      b1: 14,
      s1: -2,
      a1: 0.30,
      o2: const Offset(0, 2),
      b2: 5,
      a2: 0.18,
    ),
    lg: _pair(
      _darkInk,
      o1: const Offset(0, 12),
      b1: 24,
      s1: -4,
      a1: 0.36,
      o2: const Offset(0, 4),
      b2: 10,
      s2: -2,
      a2: 0.22,
    ),
    xl: _pair(
      _darkInk,
      o1: const Offset(0, 20),
      b1: 32,
      s1: -6,
      a1: 0.42,
      o2: const Offset(0, 8),
      b2: 14,
      s2: -4,
      a2: 0.24,
    ),
    focus: [
      BoxShadow(
        color: AppColors.indigo400.withValues(alpha: 0.45),
        spreadRadius: 3,
      ),
    ],
    brandGlow: [
      BoxShadow(
        color: AppColors.indigo500.withValues(alpha: 0.26),
        offset: const Offset(0, 8),
        blurRadius: 20,
      ),
    ],
  );
}
