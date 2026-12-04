import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_theme_presets.dart';
import 'package:business_manager/core/theme/glass_performance_cubit.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:flutter/foundation.dart';
import 'package:g1455/g1455.dart';
import 'package:material_ui/material_ui.dart';

/// Where a piece of Liquid Glass sits. Each role receives its own optical
/// finish (blur, frost transmission, and luminous rim) matching iOS material
/// separation between content, navigation bars, overlays, and controls.
enum AppLiquidGlassRole {
  /// Focal cards and tiles.
  card,

  /// App bars, sidebars, tab bars, and sticky action bars.
  chrome,

  /// Dialogs, bottom sheets, popup menus, and toasts lifted above everything.
  overlay,

  /// Buttons, chips, switches, and search fields.
  control,
}

/// Resolved adaptive rendering capabilities for StitchFlow's 3-tier surface
/// system (`Classic Solid`, `Modern Frosted Glass`, `Liquid Glass`), backed by
/// `g1455` (`GlassHost` + `GlassSurface` + `GlassTier`).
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
    this.tier = AppGlassTier.high,
    bool? enableLiquidContent,
  }) : enableLiquidContent = enableLiquidContent ?? enableLiquidShader;

  final AppSurfaceStyle style;
  final bool enableBackdropBlur;

  /// `true` when `g1455` single-pass `GlassHost` / `GlassSurface` rendering is
  /// active across all supported platforms when `Liquid Glass` is selected.
  final bool enableLiquidShader;

  /// `true` when the backdrop paints the static Liquid mesh canvas (Impeller
  /// mobile/macOS platforms); falls back to cached ambient orbs elsewhere.
  final bool enableMeshCanvas;
  final double chromeBlurSigma;
  final double cardBlurSigma;
  final Brightness brightness;
  final bool isCompact;

  /// Glass quality tier in effect (Settings → Appearance → Glass quality).
  final AppGlassTier tier;

  /// `true` when interactive controls and focal cards also render via `g1455`
  /// glass surfaces (while repeating list rows stay translucent for 120Hz scroll).
  final bool enableLiquidContent;

  /// Resolves the `g1455` [GlassTier] rung for this context.
  ///
  /// High & Balanced run [GlassTier.full] (`GlassHost` shared capture);
  /// Performance (and Modern Glass) run [GlassTier.cheap] (0.79px luminous rim
  /// + affine tint with zero backdrop capture readbacks); Classic Solid runs
  /// [GlassTier.opaque].
  GlassTier get g1455Tier {
    if (style == AppSurfaceStyle.classicSolid) return GlassTier.opaque;
    if (!enableLiquidShader || tier == AppGlassTier.performance) {
      return GlassTier.cheap;
    }
    return GlassTier.full;
  }

  /// Whether a widget with [role] should render via `g1455` [GlassSurface]
  /// (`true`) or via crisp scroll-safe translucent panel (`false`).
  bool usesLiveGlassFor({
    required AppLiquidGlassRole role,
    bool isScrollable = false,
    bool forceStandard = false,
  }) {
    if (!enableLiquidShader || tier == AppGlassTier.performance) {
      return false;
    }
    if ((isScrollable || forceStandard) &&
        (role == AppLiquidGlassRole.card ||
            role == AppLiquidGlassRole.control)) {
      return false;
    }
    return true;
  }

  /// Forces [enableLiquidShader] on or off for widget tests. `null` = automatic.
  @visibleForTesting
  static bool? debugLiquidShaderOverride;

  /// Checked once: binding never changes during a run.
  static bool get isTestBinding => _isTestBinding ??= WidgetsBinding
      .instance
      .runtimeType
      .toString()
      .contains('Test');
  static bool? _isTestBinding;

  /// Whether the organic `OMeshGradient` mesh package runs cleanly on the
  /// current platform (native Impeller mobile/macOS). Note: `g1455` optical
  /// glass works across all platforms including Windows and Web.
  static bool get supportsMeshGradient {
    if (kIsWeb || isTestBinding) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  static AppGlassQuality resolve(BuildContext context) {
    final tokens = context.surfaceTokens;
    final style = tokens.surfaceStyle;
    final brightness = Theme.of(context).brightness;
    if (style == AppSurfaceStyle.classicSolid) {
      return AppGlassQuality(
        style: AppSurfaceStyle.classicSolid,
        enableBackdropBlur: false,
        enableLiquidShader: false,
        enableMeshCanvas: false,
        chromeBlurSigma: 0,
        cardBlurSigma: 0,
        brightness: brightness,
      );
    }

    final isCompact = context.isCompactDensity;
    final highContrast = MediaQuery.maybeHighContrastOf(context) ?? false;
    final isAurora = style == AppSurfaceStyle.liquidAurora;
    final tier = AppGlassTierScope.of(context);

    final liquid =
        isAurora &&
        tier != AppGlassTier.performance &&
        (debugLiquidShaderOverride ?? (!isTestBinding && !highContrast));

    final double sigma = switch (tier) {
      AppGlassTier.high => isCompact ? 8.0 : (isAurora ? 12.0 : 12.0),
      AppGlassTier.balanced => 8.0,
      AppGlassTier.performance => 0.0,
    };

    return AppGlassQuality(
      style: style,
      enableBackdropBlur: tier != AppGlassTier.performance,
      enableLiquidShader: liquid,
      enableLiquidContent: liquid,
      enableMeshCanvas: isAurora && supportsMeshGradient && !isCompact,
      chromeBlurSigma: sigma,
      cardBlurSigma: tier == AppGlassTier.high ? sigma : 0.0,
      brightness: brightness,
      isCompact: isCompact,
      tier: tier,
    );
  }

  /// Resolves the `g1455` [GlassTierChoice] for [GlassHost] at the app root.
  static GlassTierChoice hostTierFor({
    required AppSurfaceStyle surfaceStyle,
    required AppGlassTier tier,
    bool highContrast = false,
  }) {
    if (surfaceStyle == AppSurfaceStyle.classicSolid) {
      return const GlassTierChoice(
        GlassTier.opaque,
        GlassTierReason.pinnedByHost,
      );
    }
    if (surfaceStyle != AppSurfaceStyle.liquidAurora) {
      return const GlassTierChoice(
        GlassTier.cheap,
        GlassTierReason.pinnedByHost,
      );
    }
    if (debugLiquidShaderOverride == false ||
        (isTestBinding && debugLiquidShaderOverride != true) ||
        highContrast ||
        tier == AppGlassTier.performance) {
      return const GlassTierChoice(
        GlassTier.cheap,
        GlassTierReason.deviceCeiling,
      );
    }
    return GlassTierChoice.byDefault;
  }

  /// Resolves the proxy capture resolution policy for [GlassHost].
  static ProxyResolution? hostResolutionFor({
    required AppSurfaceStyle surfaceStyle,
    required AppGlassTier tier,
  }) {
    if (surfaceStyle != AppSurfaceStyle.liquidAurora) return null;
    return switch (tier) {
      AppGlassTier.high => null, // Full automatic resolution against budgetDeltaE.
      AppGlassTier.balanced => const ProxyResolution.half(),
      AppGlassTier.performance => null,
    };
  }

  /// Calibrated `g1455` [GlassFinish] per role and brightness.
  ///
  /// Preserves `g1455`'s measured finish names (`regularLight`, `regularDark`,
  /// `frosted`) so proxy resolution & damage tables apply cleanly, while tuning
  /// dark-mode alpha/rim values to stay crisp and luminous without dark smudging.
  GlassFinish finishFor(
    AppLiquidGlassRole role, {
    Color? accentTint,
  }) {
    final isDark = brightness == Brightness.dark;
    final palette = _baseNeutralTint(
      isDark: isDark,
      accentTint: accentTint,
      role: role,
    );
    final rim = isDark
        ? Color.fromRGBO(255, 255, 255, role == AppLiquidGlassRole.overlay ? 0.24 : 0.19)
        : kCalibratedRim;

    final String finishName = role == AppLiquidGlassRole.overlay
        ? GlassFinish.frosted.name
        : (isDark ? GlassFinish.regularDark.name : GlassFinish.regularLight.name);

    final double blurSigma = switch (role) {
      AppLiquidGlassRole.control => tier == AppGlassTier.balanced ? 2.0 : 2.6,
      AppLiquidGlassRole.card => tier == AppGlassTier.balanced ? 2.2 : 2.6,
      AppLiquidGlassRole.chrome => isCompact ? 2.6 : 3.2,
      AppLiquidGlassRole.overlay => isCompact ? 6.0 : 8.0,
    };

    final GlassOptics optics = switch (role) {
      AppLiquidGlassRole.control => const GlassOptics(strength: 4.5, thickness: 18),
      AppLiquidGlassRole.card => const GlassOptics(strength: 3.5, thickness: 20),
      AppLiquidGlassRole.chrome => const GlassOptics(),
      AppLiquidGlassRole.overlay => const GlassOptics(strength: 5.0, thickness: 24),
    };

    return GlassFinish(
      name: finishName,
      blurSigmaLogical: blurSigma,
      tint: palette,
      rim: rim,
      optics: optics,
    );
  }

  /// Root [GlassFinish] passed into [GlassHost.finish].
  static GlassFinish rootFinishFor({
    required Brightness brightness,
    required AppThemePreset preset,
    required AppSurfaceStyle surfaceStyle,
    AppGlassTier tier = AppGlassTier.high,
  }) {
    final palette = AppPresetPalette.of(preset);
    final isDark = brightness == Brightness.dark;
    final accent = palette.primaryFor(brightness);
    return AppGlassQuality(
      style: surfaceStyle,
      enableBackdropBlur: tier != AppGlassTier.performance,
      enableLiquidShader: surfaceStyle == AppSurfaceStyle.liquidAurora,
      enableMeshCanvas: false,
      chromeBlurSigma: 12,
      cardBlurSigma: 12,
      brightness: brightness,
      tier: tier,
    ).finishFor(AppLiquidGlassRole.chrome, accentTint: isDark ? accent : accent);
  }

  /// Soft surface tint helper for nested controls on top of glass.
  static Color liquidFill(Color base, AppLiquidGlassRole role) {
    final keep = switch (role) {
      AppLiquidGlassRole.card => 0.16,
      AppLiquidGlassRole.control => 0.18,
      AppLiquidGlassRole.chrome => 0.24,
      AppLiquidGlassRole.overlay => 0.36,
    };
    return base.withValues(alpha: base.a * keep);
  }
}

Color _baseNeutralTint({
  required bool isDark,
  required Color? accentTint,
  required AppLiquidGlassRole role,
}) {
    if (isDark) {
      final double alpha = switch (role) {
        AppLiquidGlassRole.control => 0.50,
        AppLiquidGlassRole.card => 0.56,
        AppLiquidGlassRole.chrome => 0.62,
        AppLiquidGlassRole.overlay => 0.74,
      };
      final base = Color.fromRGBO(28, 32, 44, alpha);
      if (accentTint == null) return base;
      return Color.alphaBlend(accentTint.withValues(alpha: 0.06), base);
    }

    final double alpha = switch (role) {
      AppLiquidGlassRole.control => 0.58,
      AppLiquidGlassRole.card => 0.64,
      AppLiquidGlassRole.chrome => 0.70,
      AppLiquidGlassRole.overlay => 0.80,
    };
    final base = Color.fromRGBO(250, 251, 254, alpha);
    if (accentTint == null) return base;
    return Color.alphaBlend(accentTint.withValues(alpha: 0.04), base);
}
