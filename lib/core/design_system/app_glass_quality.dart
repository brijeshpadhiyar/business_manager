import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_theme_presets.dart';
import 'package:business_manager/core/theme/glass_performance_cubit.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:flutter/foundation.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// Where a piece of Liquid Glass sits. Each role gets its own amount of frost
/// and its own readability fill, the way iOS uses different glass for content,
/// bars, sheets and buttons.
enum AppLiquidGlassRole {
  /// Cards, tiles and list rows that scroll with the page.
  card,

  /// App bars, sidebars, tab bars and sticky action bars.
  chrome,

  /// Dialogs, bottom sheets and toasts that float above everything.
  overlay,

  /// Buttons, chips and search fields.
  control,
}

/// Resolved adaptive rendering capabilities for StitchFlow's 3-tier glass
/// quality policy (`Classic Solid`, `Modern Glass`, `Liquid Glass`).
///
/// Automatically resolves shader usage and quality tiers from:
/// - Selected [AppSurfaceStyle]
/// - [AppGlassTier] (`High` -> [GlassQuality.premium], `Balanced` ->
///   [GlassQuality.standard], `Performance` -> [GlassQuality.minimal])
/// - [UiDensityMode.compact] (trims excessive frost in Compact ERP mode)
/// - Platform reduced-motion and high-contrast accessibility settings
/// - Widget tests (use BackdropFilter fallback unless overridden)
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

  /// `true` when surfaces and widgets render through `liquid_glass_widgets`
  /// shaders (`AdaptiveGlass` / `Glass*` widgets) across all platforms.
  final bool enableLiquidShader;

  /// `true` when the backdrop paints the (static) Liquid mesh wash. It is
  /// drawn once and cached, so it costs nothing per frame.
  final bool enableMeshCanvas;
  final double chromeBlurSigma;
  final double cardBlurSigma;
  final Brightness brightness;
  final bool isCompact;

  /// Glass quality tier in effect (Settings → Appearance → Glass quality).
  final AppGlassTier tier;

  /// `true` when cards, list rows, and controls also draw Liquid Glass shader
  /// shapes (not only chrome and overlays).
  final bool enableLiquidContent;

  /// Maps the active tier to `liquid_glass_widgets`'s [GlassQuality].
  /// High/Auto -> [GlassQuality.premium], Balanced -> [GlassQuality.standard],
  /// Performance (or non-Liquid styles) -> [GlassQuality.minimal].
  GlassQuality get glassQuality {
    if (!enableLiquidShader) return GlassQuality.minimal;
    return switch (tier) {
      AppGlassTier.high => GlassQuality.premium,
      AppGlassTier.balanced => GlassQuality.standard,
      AppGlassTier.performance => GlassQuality.minimal,
    };
  }

  /// Resolves the scroll-safe [GlassQuality] for a specific widget role.
  ///
  /// Scrolling content cards and controls use [GlassQuality.standard]
  /// (`LightweightLiquidGlass`) so lists stay 60/120Hz smooth with zero
  /// backdrop-capture shadow artifacts, while floating chrome, overlays, and
  /// static hero surfaces run at [GlassQuality.premium].
  GlassQuality glassQualityFor({
    required AppLiquidGlassRole role,
    bool isScrollable = false,
    bool forceStandard = false,
  }) {
    if (!enableLiquidShader || tier == AppGlassTier.performance) {
      return GlassQuality.minimal;
    }
    if (tier == AppGlassTier.balanced || forceStandard) {
      return GlassQuality.standard;
    }
    if (isScrollable &&
        (role == AppLiquidGlassRole.card ||
            role == AppLiquidGlassRole.control)) {
      return GlassQuality.standard;
    }
    return GlassQuality.premium;
  }

  /// Forces [enableLiquidShader] on or off for the Liquid Glass style, so
  /// widget tests can cover the Liquid Glass layout. `null` = automatic.
  @visibleForTesting
  static bool? debugLiquidShaderOverride;

  /// Checked once: the binding never changes during a run, and this getter
  /// is read by every glass widget on every build.
  static bool get isTestBinding => _isTestBinding ??= WidgetsBinding
      .instance
      .runtimeType
      .toString()
      .contains('Test');
  static bool? _isTestBinding;

  /// The mesh backdrop (`OMeshGradient`) runs best on native
  /// Impeller platforms (Android/iOS/macOS) and falls back to gradient orbs
  /// on Web/Windows/Linux or inside widget tests.
  static bool get supportsFragmentShaders {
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
    final canRunShaders = supportsFragmentShaders;
    final tier = AppGlassTierScope.of(context);

    final liquid =
        isAurora &&
        tier != AppGlassTier.performance &&
        (debugLiquidShaderOverride ?? (!isTestBinding && !highContrast));

    final double sigma = switch (tier) {
      AppGlassTier.high => isCompact ? 8.0 : (isAurora ? 14.0 : 12.0),
      AppGlassTier.balanced => 8.0,
      AppGlassTier.performance => 0.0,
    };

    return AppGlassQuality(
      style: style,
      enableBackdropBlur: tier != AppGlassTier.performance,
      enableLiquidShader: liquid,
      enableLiquidContent: liquid,
      enableMeshCanvas: isAurora && canRunShaders && !isCompact,
      chromeBlurSigma: sigma,
      // Balanced keeps blur only on chrome; hero cards use the frosted fill.
      cardBlurSigma: tier == AppGlassTier.high ? sigma : 0.0,
      brightness: brightness,
      isCompact: isCompact,
      tier: tier,
    );
  }

  /// Liquid Glass settings for [role], tuned for crisp, luminous refraction
  /// without heavy dark rim shading or drop-shadow muddying.
  LiquidGlassSettings liquidSettings(
    AppLiquidGlassRole role, {
    Color? accentTint,
  }) {
    final isDark = brightness == Brightness.dark;
    final base = isDark
        ? LiquidGlassSettings.ios27Dark
        : LiquidGlassSettings.ios27Light;

    final double frostScale = switch (role) {
      AppLiquidGlassRole.control => 0.55,
      AppLiquidGlassRole.card => 0.75,
      AppLiquidGlassRole.chrome => 0.95,
      AppLiquidGlassRole.overlay => 1.10,
    };
    final double blurScale = switch (role) {
      AppLiquidGlassRole.control => 0.85,
      AppLiquidGlassRole.card => 1.0,
      AppLiquidGlassRole.chrome => 1.20,
      AppLiquidGlassRole.overlay => 1.40,
    };
    final double densityFactor = isCompact ? 0.85 : 1.0;

    final Color neutralGlass = isDark
        ? const Color(0x18FFFFFF)
        : const Color(0x66FFFFFF);
    final Color tintedGlassColor = accentTint == null
        ? neutralGlass
        : Color.alphaBlend(
            accentTint.withValues(alpha: isDark ? 0.08 : 0.05),
            neutralGlass,
          );

    return base.copyWith(
      glassColor: tintedGlassColor,
      frostOpacity: (base.frostOpacity * frostScale * densityFactor).clamp(
        0.12,
        0.78,
      ),
      frostClamp: isDark ? -0.10 : 0.22,
      blur: (base.blur * blurScale * densityFactor).clamp(0.4, 20.0),
      rimShade: 0.0,
      rimShadeEnds: 0.0,
      bodyShade: 0.0,
      edgeAbsorption: 0.01,
      rimLight: isDark ? 0.85 : 0.95,
      shadowElevation: 0.0,
      shadow: const <BoxShadow>[],
      chromaticAberration: role == AppLiquidGlassRole.control
          ? 0.015
          : (role == AppLiquidGlassRole.overlay ? 0.02 : 0.01),
    );
  }

  /// Builds the root [GlassThemeData] for `LiquidGlassWidgets.wrap(...)`.
  static GlassThemeData buildRootTheme({
    required AppThemePreset preset,
    required AppSurfaceStyle surfaceStyle,
    required AppGlassTier tier,
  }) {
    if (surfaceStyle != AppSurfaceStyle.liquidAurora ||
        tier == AppGlassTier.performance) {
      return const GlassThemeData.minimal();
    }

    final quality = switch (tier) {
      AppGlassTier.high => GlassQuality.premium,
      AppGlassTier.balanced => GlassQuality.standard,
      AppGlassTier.performance => GlassQuality.minimal,
    };

    final palette = AppPresetPalette.of(preset);
    final lightTint = Color.alphaBlend(
      palette.primaryLight.withValues(alpha: 0.05),
      const Color(0x66FFFFFF),
    );
    final darkTint = Color.alphaBlend(
      palette.primaryDark.withValues(alpha: 0.08),
      const Color(0x18FFFFFF),
    );

    return GlassThemeData(
      style: GlassStyle.ios27,
      light: GlassThemeVariant.ios27Light.copyWith(
        quality: quality,
        settings: GlassThemeSettings.ios27Light.copyWith(
          glassColor: lightTint,
          frostClamp: 0.22,
          rimShade: 0.0,
          rimShadeEnds: 0.0,
          bodyShade: 0.0,
          edgeAbsorption: 0.01,
          rimLight: 0.95,
          shadowElevation: 0.0,
          shadow: const <BoxShadow>[],
        ),
      ),
      dark: GlassThemeVariant.ios27Dark.copyWith(
        quality: quality,
        settings: GlassThemeSettings.ios27Dark.copyWith(
          glassColor: darkTint,
          frostClamp: -0.10,
          rimShade: 0.0,
          rimShadeEnds: 0.0,
          bodyShade: 0.0,
          edgeAbsorption: 0.01,
          rimLight: 0.85,
          shadowElevation: 0.0,
          shadow: const <BoxShadow>[],
        ),
      ),
    );
  }

  /// Readability fill painted on top of the glass, under the content.
  static Color liquidFill(Color base, AppLiquidGlassRole role) {
    final keep = switch (role) {
      AppLiquidGlassRole.card => 0.14,
      AppLiquidGlassRole.control => 0.16,
      AppLiquidGlassRole.chrome => 0.28,
      AppLiquidGlassRole.overlay => 0.44,
    };
    return base.withValues(alpha: base.a * keep);
  }
}
