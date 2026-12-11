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
  }) => floating ? md : sm;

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
    xs: _pair(
      AppColors.shadowInk,
      o1: const Offset(0, 2),
      b1: 5,
      s1: -1,
      a1: 0.08,
      o2: const Offset(0, 1),
      b2: 2,
      a2: 0.05,
    ),
    sm: _pair(
      AppColors.shadowInk,
      o1: const Offset(0, 4),
      b1: 10,
      s1: -2,
      a1: 0.10,
      o2: const Offset(0, 2),
      b2: 4,
      s2: -1,
      a2: 0.06,
    ),
    md: _pair(
      AppColors.shadowInk,
      o1: const Offset(0, 8),
      b1: 20,
      s1: -3,
      a1: 0.13,
      o2: const Offset(0, 3),
      b2: 7,
      s2: -2,
      a2: 0.08,
    ),
    lg: _pair(
      AppColors.shadowInk,
      o1: const Offset(0, 14),
      b1: 28,
      s1: -4,
      a1: 0.16,
      o2: const Offset(0, 5),
      b2: 11,
      s2: -3,
      a2: 0.09,
    ),
    xl: _pair(
      AppColors.shadowInk,
      o1: const Offset(0, 22),
      b1: 40,
      s1: -6,
      a1: 0.19,
      o2: const Offset(0, 8),
      b2: 16,
      s2: -4,
      a2: 0.11,
    ),
    /// Keyboard focus ring (3px Teal halo).
    focus: [
      BoxShadow(
        color: AppColors.brandTeal.withValues(alpha: 0.35),
        spreadRadius: 3,
      ),
    ],
    brandGlow: [
      BoxShadow(
        color: AppColors.brandNavy.withValues(alpha: 0.24),
        offset: const Offset(0, 6),
        blurRadius: 18,
        spreadRadius: -2,
      ),
      BoxShadow(
        color: AppColors.shadowInk.withValues(alpha: 0.10),
        offset: const Offset(0, 2),
        blurRadius: 6,
      ),
    ],
  );

  static const Color _darkInk = Color(0xFF020617);

  static final AppShadows dark = AppShadows._(
    isDark: true,
    xs: _pair(
      _darkInk,
      o1: const Offset(0, 2),
      b1: 6,
      s1: -1,
      a1: 0.32,
      o2: const Offset(0, 1),
      b2: 3,
      a2: 0.20,
    ),
    sm: _pair(
      _darkInk,
      o1: const Offset(0, 4),
      b1: 12,
      s1: -2,
      a1: 0.42,
      o2: const Offset(0, 2),
      b2: 5,
      a2: 0.26,
    ),
    md: _pair(
      _darkInk,
      o1: const Offset(0, 8),
      b1: 22,
      s1: -3,
      a1: 0.50,
      o2: const Offset(0, 3),
      b2: 8,
      a2: 0.32,
    ),
    lg: _pair(
      _darkInk,
      o1: const Offset(0, 14),
      b1: 30,
      s1: -4,
      a1: 0.58,
      o2: const Offset(0, 5),
      b2: 12,
      s2: -2,
      a2: 0.36,
    ),
    xl: _pair(
      _darkInk,
      o1: const Offset(0, 22),
      b1: 42,
      s1: -6,
      a1: 0.66,
      o2: const Offset(0, 8),
      b2: 18,
      s2: -4,
      a2: 0.40,
    ),
    focus: [
      BoxShadow(
        color: AppColors.teal400.withValues(alpha: 0.42),
        spreadRadius: 3,
      ),
    ],
    brandGlow: [
      BoxShadow(
        color: AppColors.navy400.withValues(alpha: 0.32),
        offset: const Offset(0, 6),
        blurRadius: 18,
        spreadRadius: -2,
      ),
      BoxShadow(
        color: _darkInk.withValues(alpha: 0.40),
        offset: const Offset(0, 3),
        blurRadius: 8,
      ),
    ],
  );
}
