import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:material_ui/material_ui.dart';

/// Soft, layered elevation tokens calibrated across themes and surface styles.
///
/// Light mode pairs a tight contact shadow with a soft Slate 900 ambient wash.
/// Dark mode and Liquid Glass suppress muddy black drop shadows on resting/list
/// cards—relying instead on luminous hairline rims—and reserve ultra-soft
/// low-alpha ambient depth strictly for floating chrome and overlays.
///
/// Usage: `boxShadow: AppShadows.of(context).sm`
/// Surface-calibrated usage:
/// `boxShadow: AppShadows.of(context).surfaceOverlay(tokens.surfaceStyle)`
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

  /// Chips, inputs, small controls.
  final List<BoxShadow> xs;

  /// Resting cards and list tiles (empty in Dark mode to prevent smudging).
  final List<BoxShadow> sm;

  /// Raised cards, menus, floating chrome.
  final List<BoxShadow> md;

  /// Dialogs, bottom sheets, floating navigation.
  final List<BoxShadow> lg;

  /// Modals and command palettes.
  final List<BoxShadow> xl;

  /// Keyboard focus ring (3px Indigo halo).
  final List<BoxShadow> focus;

  /// Coloured glow for primary CTA and focal KPI banners — use sparingly.
  final List<BoxShadow> brandGlow;

  final bool isDark;

  static AppShadows of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  static AppShadows forBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  /// Calibrated shadow for content cards (`Classic Solid` / `Modern Glass` /
  /// `Liquid Glass`). Scrollable feed cards stay shadow-free under Liquid Glass
  /// and in Dark mode so lists remain crystal-clear during 120Hz scrolling.
  List<BoxShadow> surfaceCard(
    AppSurfaceStyle style, {
    bool elevated = false,
    bool isScrollable = false,
  }) {
    if (isScrollable || isDark) {
      return const <BoxShadow>[];
    }
    if (style == AppSurfaceStyle.liquidAurora) {
      return elevated ? xs : const <BoxShadow>[];
    }
    return elevated ? md : sm;
  }

  /// Calibrated shadow for floating navigation chrome (app bar, bottom capsule,
  /// side rail, sticky action bar, FAB).
  List<BoxShadow> surfaceChrome(
    AppSurfaceStyle style, {
    bool floating = true,
  }) {
    if (!floating) return const <BoxShadow>[];
    if (isDark) {
      return style == AppSurfaceStyle.liquidAurora
          ? md
          : const <BoxShadow>[];
    }
    return style == AppSurfaceStyle.liquidAurora ? sm : md;
  }

  /// Calibrated shadow for lifted overlays (dialogs, sheets, menus, toasts).
  List<BoxShadow> surfaceOverlay(AppSurfaceStyle style) {
    if (isDark) {
      return style == AppSurfaceStyle.liquidAurora ? md : lg;
    }
    return style == AppSurfaceStyle.liquidAurora ? lg : xl;
  }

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
        color: AppColors.shadowInk.withValues(alpha: 0.045),
        offset: const Offset(0, 1),
        blurRadius: 2,
      ),
    ],
    sm: _pair(
      AppColors.shadowInk,
      o1: const Offset(0, 1),
      b1: 3,
      a1: 0.065,
      o2: const Offset(0, 1),
      b2: 2,
      s2: -1,
      a2: 0.045,
    ),
    md: _pair(
      AppColors.shadowInk,
      o1: const Offset(0, 4),
      b1: 8,
      s1: -1,
      a1: 0.075,
      o2: const Offset(0, 2),
      b2: 4,
      s2: -2,
      a2: 0.05,
    ),
    lg: _pair(
      AppColors.shadowInk,
      o1: const Offset(0, 10),
      b1: 18,
      s1: -3,
      a1: 0.09,
      o2: const Offset(0, 4),
      b2: 8,
      s2: -4,
      a2: 0.06,
    ),
    xl: _pair(
      AppColors.shadowInk,
      o1: const Offset(0, 18),
      b1: 28,
      s1: -6,
      a1: 0.11,
      o2: const Offset(0, 8),
      b2: 12,
      s2: -6,
      a2: 0.07,
    ),
    focus: [
      BoxShadow(
        color: AppColors.indigo500.withValues(alpha: 0.35),
        spreadRadius: 3,
      ),
    ],
    brandGlow: [
      BoxShadow(
        color: AppColors.indigo600.withValues(alpha: 0.22),
        offset: const Offset(0, 8),
        blurRadius: 22,
      ),
    ],
  );

  static final AppShadows dark = AppShadows._(
    isDark: true,
    // Dark cards & controls rely on luminous hairline borders rather than dark
    // black smudges, keeping scroll surfaces clean and crisp.
    xs: const <BoxShadow>[],
    sm: const <BoxShadow>[],
    md: _pair(
      Colors.black,
      o1: const Offset(0, 4),
      b1: 10,
      s1: -2,
      a1: 0.16,
      o2: const Offset(0, 1),
      b2: 3,
      a2: 0.10,
    ),
    lg: _pair(
      Colors.black,
      o1: const Offset(0, 10),
      b1: 20,
      s1: -4,
      a1: 0.22,
      o2: const Offset(0, 4),
      b2: 8,
      s2: -4,
      a2: 0.14,
    ),
    xl: _pair(
      Colors.black,
      o1: const Offset(0, 16),
      b1: 28,
      s1: -6,
      a1: 0.28,
      o2: const Offset(0, 6),
      b2: 12,
      s2: -6,
      a2: 0.16,
    ),
    focus: [
      BoxShadow(
        color: AppColors.indigo400.withValues(alpha: 0.45),
        spreadRadius: 3,
      ),
    ],
    brandGlow: [
      BoxShadow(
        color: AppColors.indigo500.withValues(alpha: 0.24),
        offset: const Offset(0, 6),
        blurRadius: 18,
      ),
    ],
  );
}
