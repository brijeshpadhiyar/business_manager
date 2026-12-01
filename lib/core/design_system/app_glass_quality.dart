import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/theme/glass_performance_cubit.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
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
/// Automatically scales blur sigmas and shader usage based on:
/// - Selected [AppSurfaceStyle]
/// - [UiDensityMode.compact] (preserves 120Hz crispness in Compact ERP mode)
/// - Platform reduced-motion and high-contrast accessibility settings
/// - Widget tests (always use the plain BackdropFilter path)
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

  /// `true` when surfaces should render iOS-style Liquid Glass through
  /// `liquid_glass_renderer`. The package picks full refraction on Impeller +
  /// Flutter GPU (iOS, Android, macOS) and its `FakeGlass` lookalike (frost,
  /// glint, rim, inner shadow, no refraction) everywhere else.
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

  /// `true` when cards and controls (not only chrome and overlays) draw a
  /// Liquid Glass shader shape. Off on the Balanced tier.
  final bool enableLiquidContent;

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
      enableLiquidContent: liquid && tier == AppGlassTier.high,
      enableMeshCanvas: isAurora && canRunShaders && !isCompact,
      chromeBlurSigma: sigma,
      // Balanced keeps blur only on chrome; hero cards use the frosted fill.
      cardBlurSigma: tier == AppGlassTier.high ? sigma : 0.0,
      brightness: brightness,
      isCompact: isCompact,
      tier: tier,
    );
  }

  /// Liquid Glass settings for [role], fitted to Apple's iOS 27 regular glass.
  ///
  /// `tintAmount` is Apple's Liquid Glass slider (0 = clear, 1 = tinted): bars
  /// and sheets sit over busy content, so they get more frost than cards.
  /// Compact density trims the frost a little so dense ERP screens stay crisp.
  LiquidGlassSettings liquidSettings(AppLiquidGlassRole role) {
    final tintAmount = switch (role) {
      AppLiquidGlassRole.card => 0.25,
      AppLiquidGlassRole.control => 0.15,
      AppLiquidGlassRole.chrome => 0.55,
      AppLiquidGlassRole.overlay => 0.8,
    };
    return LiquidGlassSettings.ios27Regular(
      brightness: brightness,
      tintAmount: isCompact ? tintAmount * 0.8 : tintAmount,
    );
  }

  /// Per-shape colour of the glass, tinted lightly with the theme preset's
  /// primary colour so every preset colours its glass.
  LiquidGlassAppearance liquidAppearance(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return LiquidGlassAppearance.ios27Regular(
      brightness: brightness,
      tint: accent.withValues(
        alpha: brightness == Brightness.dark ? 0.06 : 0.04,
      ),
    );
  }

  /// Readability fill painted on top of the glass, under the content.
  ///
  /// The shader already frosts and tints, so the opaque token fills used by
  /// the BackdropFilter path would hide the refraction. This keeps part of
  /// [base] so text contrast stays close to the other surface styles.
  static Color liquidFill(Color base, AppLiquidGlassRole role) {
    final keep = switch (role) {
      AppLiquidGlassRole.card => 0.38,
      AppLiquidGlassRole.control => 0.30,
      AppLiquidGlassRole.chrome => 0.45,
      AppLiquidGlassRole.overlay => 0.60,
    };
    return base.withValues(alpha: base.a * keep);
  }
}
