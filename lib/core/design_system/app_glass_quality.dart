import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_theme_presets.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:g1455/g1455.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic role for a Liquid Glass surface, mapping to calibrated iOS-grade
/// optical finishes, refraction profiles, and blur depths.
enum AppLiquidGlassRole {
  /// Content, hero, and scrollable cards.
  card,

  /// App bars, sidebars, tab bars, and sticky action bars.
  chrome,

  /// Dialogs, bottom sheets, popup menus, pickers, and toasts lifted above everything.
  overlay,

  /// Buttons, capsule chips, switches, and inputs.
  control,
}

/// Resolved high-fidelity rendering capabilities for StitchFlow's two glass
/// surface styles (`Modern Frosted Glass` and `Liquid Glass`), backed by
/// `g1455` (`GlassHost` + `GlassSurface` + `GlassScrollEdge`) at permanently
/// locked **High** resolution across all compatible systems.
@immutable
final class AppGlassQuality {
  const AppGlassQuality({
    required this.style,
    required this.enableBackdropBlur,
    required this.enableLiquidShader,
    required this.enableMeshCanvas,
    required this.chromeBlurSigma,
    required this.cardBlurSigma,
    this.brightness = Brightness.light,
    this.isCompact = false,
  }) : enableLiquidContent = enableLiquidShader;

  final AppSurfaceStyle style;
  final bool enableBackdropBlur;

  /// `true` when `Liquid Glass` (`g1455` single-pass `GlassHost` +
  /// `GlassSurface` refraction) is active across the system.
  final bool enableLiquidShader;

  /// `true` when the backdrop paints the static aurora mesh wash (`Liquid Glass`).
  final bool enableMeshCanvas;
  final double chromeBlurSigma;
  final double cardBlurSigma;
  final Brightness brightness;
  final bool isCompact;

  /// `true` when interactive controls and cards render via `g1455` optical
  /// glass surfaces.
  final bool enableLiquidContent;

  /// Always-high `g1455` [GlassTier] rung (`full` for Liquid Glass, `cheap`
  /// when Modern Frosted Glass is selected so `GlassHost` stays idle).
  GlassTier get g1455Tier =>
      enableLiquidShader ? GlassTier.full : GlassTier.cheap;

  static AppGlassQuality resolve(BuildContext context) {
    final tokens = context.surfaceTokens;
    final style = tokens.surfaceStyle;
    final brightness = Theme.of(context).brightness;
    final isCompact = context.isCompactDensity;
    final isAurora = style == AppSurfaceStyle.liquidAurora;

    return AppGlassQuality(
      style: style,
      enableBackdropBlur: true,
      enableLiquidShader: isAurora,
      enableMeshCanvas: isAurora,
      chromeBlurSigma: isCompact ? 10.0 : 14.0,
      cardBlurSigma: isCompact ? 8.0 : 12.0,
      brightness: brightness,
      isCompact: isCompact,
    );
  }

  /// Resolves the `g1455` [GlassTierChoice] for root [GlassHost].
  static GlassTierChoice hostTierFor(AppSurfaceStyle surfaceStyle) {
    if (surfaceStyle == AppSurfaceStyle.liquidAurora) {
      return GlassTierChoice.byDefault;
    }
    return const GlassTierChoice(
      GlassTier.cheap,
      GlassTierReason.pinnedByHost,
    );
  }

  /// Resolves full-fidelity 1:1 proxy resolution for [GlassHost] when Liquid
  /// Glass is active.
  static ProxyResolution? hostResolutionFor(AppSurfaceStyle surfaceStyle) =>
      surfaceStyle == AppSurfaceStyle.liquidAurora
      ? const ProxyResolution.full()
      : null;

  /// Calibrated `g1455` [GlassFinish] per role, balancing iOS frosted depth,
  /// crisp specular rims, and reliable foreground/overlay legibility.
  GlassFinish finishFor(
    AppLiquidGlassRole role, {
    Color? accentTint,
    bool sharpEdges = false,
  }) {
    final isDark = brightness == Brightness.dark;
    final tint = _calibratedGlassTint(
      isDark: isDark,
      accentTint: accentTint,
      role: role,
    );
    final rim = Color.fromRGBO(
      255,
      255,
      255,
      isDark
          ? switch (role) {
              AppLiquidGlassRole.control => 0.32,
              AppLiquidGlassRole.card => 0.26,
              AppLiquidGlassRole.chrome => 0.24,
              AppLiquidGlassRole.overlay => 0.30,
            }
          : switch (role) {
              AppLiquidGlassRole.control => 0.38,
              AppLiquidGlassRole.card => 0.35,
              AppLiquidGlassRole.chrome => 0.26,
              AppLiquidGlassRole.overlay => 0.42,
            },
    );

    final String finishName = switch (role) {
      AppLiquidGlassRole.overlay => GlassFinish.frosted.name,
      _ => isDark ? GlassFinish.regularDark.name : GlassFinish.regularLight.name,
    };

    final double blurSigma = switch (role) {
      AppLiquidGlassRole.control => 6.0,
      AppLiquidGlassRole.card => 8.0,
      AppLiquidGlassRole.chrome => 12.0,
      AppLiquidGlassRole.overlay => 14.0,
    };

    final GlassOptics optics = sharpEdges
        ? GlassOptics.none
        : switch (role) {
            AppLiquidGlassRole.control => const GlassOptics(
              thickness: 14,
              strength: -16.0,
              edgePower: 1.8,
              shoulder: 0.6,
              zoom: 1.02,
            ),
            AppLiquidGlassRole.card => const GlassOptics(
              thickness: 16,
              strength: -18.0,
            ),
            AppLiquidGlassRole.chrome => const GlassOptics(
              thickness: 14,
              strength: -16.0,
            ),
            AppLiquidGlassRole.overlay => const GlassOptics(
              thickness: 16,
              strength: -18.0,
            ),
          };

    return GlassFinish(
      name: finishName,
      blurSigmaLogical: blurSigma,
      tint: tint,
      rim: rim,
      optics: optics,
    );
  }

  /// Root [GlassFinish] installed on [GlassHost].
  static GlassFinish rootFinishFor({
    required Brightness brightness,
    required AppThemePreset preset,
    required AppSurfaceStyle surfaceStyle,
  }) {
    final accent = AppPresetPalette.of(preset).primaryFor(brightness);
    return AppGlassQuality(
      style: surfaceStyle,
      enableBackdropBlur: true,
      enableLiquidShader: surfaceStyle == AppSurfaceStyle.liquidAurora,
      enableMeshCanvas: surfaceStyle == AppSurfaceStyle.liquidAurora,
      chromeBlurSigma: 14.0,
      cardBlurSigma: 12.0,
      brightness: brightness,
    ).finishFor(AppLiquidGlassRole.chrome, accentTint: accent);
  }

  /// Translucent vibrancy fill for nested controls inside an outer glass panel
  /// or semantic CTAs (`primary` / `destructive` buttons).
  static Color liquidFill(Color base, AppLiquidGlassRole role) {
    final keep = switch (role) {
      AppLiquidGlassRole.card => 0.35,
      AppLiquidGlassRole.control => 0.62,
      AppLiquidGlassRole.chrome => 0.55,
      AppLiquidGlassRole.overlay => 0.88,
    };
    return base.withValues(alpha: (base.a * keep).clamp(0.18, 0.94));
  }
}

Color _calibratedGlassTint({
  required bool isDark,
  required Color? accentTint,
  required AppLiquidGlassRole role,
}) {
  if (isDark) {
    final double alpha = switch (role) {
      AppLiquidGlassRole.control => 0.32,
      AppLiquidGlassRole.card => 0.34,
      AppLiquidGlassRole.chrome => 0.62,
      AppLiquidGlassRole.overlay => 0.80,
    };
    final base = Color.fromRGBO(20, 25, 42, alpha);
    if (accentTint == null) return base;
    return Color.alphaBlend(accentTint.withValues(alpha: 0.08), base);
  }

  final double alpha = switch (role) {
    AppLiquidGlassRole.control => 0.34,
    AppLiquidGlassRole.card => 0.38,
    AppLiquidGlassRole.chrome => 0.68,
    AppLiquidGlassRole.overlay => 0.84,
  };
  final base = Color.fromRGBO(252, 253, 255, alpha);
  if (accentTint == null) return base;
  return Color.alphaBlend(accentTint.withValues(alpha: 0.05), base);
}
