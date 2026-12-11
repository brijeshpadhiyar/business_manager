import 'package:business_manager/core/design_system/app_theme_presets.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:material_ui/material_ui.dart';

/// StitchFlow Brand Color System — Two-Color Navy (`#142D4E`) & Teal (`#159B91`).
///
/// Uses strictly two brand hues (Navy + Teal) paired with neutral Slate
/// surfaces. Semantic status colors are reserved exclusively for genuine
/// business/status states (success, warning, error, info, reversed).
/// All text/background pairs target WCAG 2.2 AA contrast.
abstract final class AppColors {
  // ── Primary Brand Navy (#142D4E) ───────────────────────────────────────────
  static const Color navy50 = Color(0xFFEDF2F8);
  static const Color navy100 = Color(0xFFD6E1EE);
  static const Color navy200 = Color(0xFFAEBFD8);
  static const Color navy300 = Color(0xFF7F9CC2);
  static const Color navy400 = Color(0xFF587CA8);
  static const Color navy500 = Color(0xFF2E527F);
  static const Color navy600 = Color(0xFF1D3B63);
  static const Color navy700 = Color(0xFF142D4E);
  static const Color navy800 = Color(0xFF0F233D);
  static const Color navy900 = Color(0xFF0A182B);
  static const Color navy950 = Color(0xFF060E1A);

  // ── Secondary Brand Teal (#159B91) ─────────────────────────────────────────
  static const Color teal50 = Color(0xFFE8F7F5);
  static const Color teal100 = Color(0xFFC7ECE8);
  static const Color teal200 = Color(0xFF8FDAD2);
  static const Color teal300 = Color(0xFF4EC5BA);
  static const Color teal400 = Color(0xFF26AFA4);
  static const Color teal500 = Color(0xFF159B91);
  static const Color teal600 = Color(0xFF0F7E75);
  static const Color teal700 = Color(0xFF0B6B63);
  static const Color teal800 = Color(0xFF084F4A);
  static const Color teal900 = Color(0xFF053834);
  static const Color teal950 = Color(0xFF02221F);

  // ── Slate (neutral) ────────────────────────────────────────────────────────
  static const Color slate50 = Color(0xFFF8FAFC);
  static const Color slate100 = Color(0xFFF1F5F9);
  static const Color slate200 = Color(0xFFE2E8F0);
  static const Color slate300 = Color(0xFFCBD5E1);
  static const Color slate400 = Color(0xFF94A3B8);
  static const Color slate500 = Color(0xFF64748B);
  static const Color slate600 = Color(0xFF475569);
  static const Color slate700 = Color(0xFF334155);
  static const Color slate800 = Color(0xFF1E293B);
  static const Color slate900 = Color(0xFF0F172A);
  static const Color slate950 = Color(0xFF020617);

  // ── Brand roles ────────────────────────────────────────────────────────────
  static const Color brandNavy = Color(0xFF142D4E);
  static const Color brandTeal = Color(0xFF159B91);
  static const Color brandPrimary = brandNavy;
  static const Color brandSecondary = brandTeal;
  static const Color brandSurface = slate50;

  /// Ink used for shadows in light mode (tinted, never pure black).
  static const Color shadowInk = slate900;

  // ── Light surfaces ─────────────────────────────────────────────────────────
  static const Color lightBackground = slate50;
  static const Color lightCardSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceSunken = slate100;
  static const Color lightBorder = slate200;
  static const Color lightBorderStrong = slate300;

  // ── Dark surfaces (navy-tinted night) ──────────────────────────────────────
  static const Color darkBackground = Color(0xFF09111E);
  static const Color darkSurfaceLowest = Color(0xFF060C16);
  static const Color darkSurface = Color(0xFF09111E);
  static const Color darkSurfaceLow = Color(0xFF0F1A2C);
  static const Color darkSurfaceContainer = Color(0xFF132238);
  static const Color darkSurfaceHigh = Color(0xFF172943);
  static const Color darkSurfaceHighest = Color(0xFF1E3352);
  static const Color darkBorder = Color(0xFF233857);
  static const Color darkBorderStrong = Color(0xFF314C73);

  // Theme seed aliases
  static const Color primarySeed = brandPrimary;
  static const Color secondarySeed = brandSecondary;

  // Light semantic colors (status-only, WCAG 2.2 AA)
  static const Color lightGoodStock = Color(0xFF166534);
  static const Color lightGoodStockContainer = Color(0xFFDCFCE7);
  static const Color lightPending = Color(0xFFB45309);
  static const Color lightPendingContainer = Color(0xFFFEF3C7);
  static const Color lightDamaged = Color(0xFFB91C1C);
  static const Color lightDamagedContainer = Color(0xFFFEE2E2);
  static const Color lightAdvanceCredit = Color(0xFF0369A1);
  static const Color lightAdvanceCreditContainer = Color(0xFFE0F2FE);
  static const Color lightReversed = Color(0xFF6D28D9);
  static const Color lightReversedContainer = Color(0xFFEDE9FE);
  static const Color lightInfo = navy700;
  static const Color lightInfoContainer = navy50;

  // Dark semantic colors (status-only, WCAG 2.2 AA)
  static const Color darkGoodStock = Color(0xFF4ADE80);
  static const Color darkGoodStockContainer = Color(0xFF14532D);
  static const Color darkPending = Color(0xFFFCD34D);
  static const Color darkPendingContainer = Color(0xFF78350F);
  static const Color darkDamaged = Color(0xFFFCA5A5);
  static const Color darkDamagedContainer = Color(0xFF7F1D1D);
  static const Color darkAdvanceCredit = Color(0xFF7DD3FC);
  static const Color darkAdvanceCreditContainer = Color(0xFF0C4A6E);
  static const Color darkReversed = Color(0xFFC4B5FD);
  static const Color darkReversedContainer = Color(0xFF4C1D95);
  static const Color darkInfo = navy300;
  static const Color darkInfoContainer = navy900;

  /// Text on the dark-mode error colour (deep red, red-950).
  static const Color darkOnError = Color(0xFF450A0A);

  /// Brand hero gradient: Navy 800 → Brand Navy (#142D4E) → Teal 600.
  static const LinearGradient heroGradientLight = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navy800, brandNavy, teal600],
    stops: [0.0, 0.56, 1.0],
  );

  static const LinearGradient heroGradientDark = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navy950, navy800, teal900],
    stops: [0.0, 0.56, 1.0],
  );

  /// Text, icons and glass on top of [heroGradientLight] / [heroGradientDark].
  static const Color onHero = Color(0xFFFFFFFF);

  /// Secondary text on the hero gradient.
  static const Color onHeroMuted = Color(0xE0FFFFFF);

  /// Primary button gradient sheen.
  static const LinearGradient primaryButtonGradientLight = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [brandNavy, navy800],
  );

  static const LinearGradient primaryButtonGradientDark = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navy300, navy400],
  );
}

/// Custom ThemeExtension exposing business-domain semantic colors cleanly
/// across Light and Dark themes.
@immutable
final class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.goodStock,
    required this.goodStockContainer,
    required this.pending,
    required this.pendingContainer,
    required this.damaged,
    required this.damagedContainer,
    required this.advanceCredit,
    required this.advanceCreditContainer,
    this.reversed = AppColors.lightReversed,
    this.reversedContainer = AppColors.lightReversedContainer,
  });

  static const AppSemanticColors light = AppSemanticColors(
    goodStock: AppColors.lightGoodStock,
    goodStockContainer: AppColors.lightGoodStockContainer,
    pending: AppColors.lightPending,
    pendingContainer: AppColors.lightPendingContainer,
    damaged: AppColors.lightDamaged,
    damagedContainer: AppColors.lightDamagedContainer,
    advanceCredit: AppColors.lightAdvanceCredit,
    advanceCreditContainer: AppColors.lightAdvanceCreditContainer,
    reversed: AppColors.lightReversed,
    reversedContainer: AppColors.lightReversedContainer,
  );

  static const AppSemanticColors dark = AppSemanticColors(
    goodStock: AppColors.darkGoodStock,
    goodStockContainer: AppColors.darkGoodStockContainer,
    pending: AppColors.darkPending,
    pendingContainer: AppColors.darkPendingContainer,
    damaged: AppColors.darkDamaged,
    damagedContainer: AppColors.darkDamagedContainer,
    advanceCredit: AppColors.darkAdvanceCredit,
    advanceCreditContainer: AppColors.darkAdvanceCreditContainer,
    reversed: AppColors.darkReversed,
    reversedContainer: AppColors.darkReversedContainer,
  );

  final Color goodStock;
  final Color goodStockContainer;
  final Color pending;
  final Color pendingContainer;
  final Color damaged;
  final Color damagedContainer;
  final Color advanceCredit;
  final Color advanceCreditContainer;
  final Color reversed;
  final Color reversedContainer;

  @override
  AppSemanticColors copyWith({
    Color? goodStock,
    Color? goodStockContainer,
    Color? pending,
    Color? pendingContainer,
    Color? damaged,
    Color? damagedContainer,
    Color? advanceCredit,
    Color? advanceCreditContainer,
    Color? reversed,
    Color? reversedContainer,
  }) {
    return AppSemanticColors(
      goodStock: goodStock ?? this.goodStock,
      goodStockContainer: goodStockContainer ?? this.goodStockContainer,
      pending: pending ?? this.pending,
      pendingContainer: pendingContainer ?? this.pendingContainer,
      damaged: damaged ?? this.damaged,
      damagedContainer: damagedContainer ?? this.damagedContainer,
      advanceCredit: advanceCredit ?? this.advanceCredit,
      advanceCreditContainer:
          advanceCreditContainer ?? this.advanceCreditContainer,
      reversed: reversed ?? this.reversed,
      reversedContainer: reversedContainer ?? this.reversedContainer,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      goodStock: Color.lerp(goodStock, other.goodStock, t)!,
      goodStockContainer: Color.lerp(
        goodStockContainer,
        other.goodStockContainer,
        t,
      )!,
      pending: Color.lerp(pending, other.pending, t)!,
      pendingContainer: Color.lerp(
        pendingContainer,
        other.pendingContainer,
        t,
      )!,
      damaged: Color.lerp(damaged, other.damaged, t)!,
      damagedContainer: Color.lerp(
        damagedContainer,
        other.damagedContainer,
        t,
      )!,
      advanceCredit: Color.lerp(advanceCredit, other.advanceCredit, t)!,
      advanceCreditContainer: Color.lerp(
        advanceCreditContainer,
        other.advanceCreditContainer,
        t,
      )!,
      reversed: Color.lerp(reversed, other.reversed, t)!,
      reversedContainer: Color.lerp(
        reversedContainer,
        other.reversedContainer,
        t,
      )!,
    );
  }
}

/// Colorblind-safe categorical palette led by StitchFlow Navy & Teal for
/// multi-series charts and distribution bars.
abstract final class AppChartPalette {
  static const List<Color> light = <Color>[
    AppColors.brandNavy, // Primary Navy (#142D4E)
    AppColors.brandTeal, // Secondary Teal (#159B91)
    AppColors.navy500, // Mid Navy (#2E527F)
    AppColors.teal700, // Deep Teal (#0B6B63)
    AppColors.slate600, // Slate (#475569)
    AppColors.navy600, // Navy 600 (#1D3B63)
    AppColors.teal600, // Teal 600 (#0F7E75)
  ];

  static const List<Color> dark = <Color>[
    AppColors.navy300, // Soft Navy (#7F9CC2)
    AppColors.teal300, // Bright Teal (#4EC5BA)
    AppColors.navy200, // Pale Navy (#AEBFD8)
    AppColors.teal400, // Teal 400 (#26AFA4)
    AppColors.slate300, // Slate 300 (#CBD5E1)
    AppColors.navy400, // Navy 400 (#587CA8)
    AppColors.teal200, // Teal 200 (#8FDAD2)
  ];

  static List<Color> categorical(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;
}

/// Surface tokens for StitchFlow's adaptive glass & surface system.
@immutable
final class AppSurfaceTokens extends ThemeExtension<AppSurfaceTokens> {
  const AppSurfaceTokens({
    required this.surfaceStyle,
    required this.preset,
    required this.glassFill,
    required this.glassFillStrong,
    required this.glassBorder,
    required this.glassHighlightTop,
    required this.glassHighlightBottom,
    required this.cardShadow,
    required this.ambientGlow,
    required this.subtleTint,
    required this.navGlassFill,
    required this.navGlassBorder,
    required this.inputGlassFill,
    required this.dialogGlassFill,
    required this.backdropTop,
    required this.backdropMid,
    required this.backdropBottom,
    required this.orbPrimary,
    required this.orbSecondary,
    required this.orbAccent,
  });

  /// Resolves surface tokens for [brightness], [style], and [preset].
  factory AppSurfaceTokens.resolve({
    required Brightness brightness,
    AppSurfaceStyle style = AppSurfaceStyle.modernGlass,
    AppThemePreset preset = AppThemePreset.navyTeal,
  }) {
    final isDark = brightness == Brightness.dark;
    final palette = AppPresetPalette.of(preset);
    final primaryAccent = palette.primaryFor(brightness);
    final orb1 = isDark ? palette.accentOrbDark : palette.accentOrbLight;
    final orb2 = isDark ? palette.secondaryOrbDark : palette.secondaryOrbLight;
    final orb3 = isDark ? palette.tertiaryDark : palette.tertiaryLight;

    final isAurora = style == AppSurfaceStyle.liquidAurora;
    if (isDark) {
      final darkFill = palette.surfaceContainerDark.withValues(
        alpha: isAurora ? 0.34 : 0.86,
      );
      final darkFillStrong = palette.surfaceHighDark.withValues(
        alpha: isAurora ? 0.88 : 0.96,
      );
      return AppSurfaceTokens(
        surfaceStyle: style,
        preset: preset,
        glassFill: darkFill,
        glassFillStrong: darkFillStrong,
        glassBorder: Color.alphaBlend(
          Colors.white.withValues(alpha: isAurora ? 0.24 : 0.14),
          palette.borderDark,
        ),
        glassHighlightTop: Color.alphaBlend(
          Colors.white.withValues(alpha: isAurora ? 0.12 : 0.05),
          darkFill,
        ),
        glassHighlightBottom: Color.alphaBlend(
          palette.surfaceLowestDark.withValues(alpha: isAurora ? 0.18 : 0.10),
          darkFill,
        ),
        cardShadow: const Color(
          0xFF020617,
        ).withValues(alpha: isAurora ? 0.36 : 0.44),
        ambientGlow: primaryAccent.withValues(alpha: isAurora ? 0.20 : 0.10),
        subtleTint: primaryAccent.withValues(alpha: isAurora ? 0.14 : 0.08),
        navGlassFill: palette.surfaceLowDark.withValues(
          alpha: isAurora ? 0.64 : 0.88,
        ),
        navGlassBorder: Color.alphaBlend(
          Colors.white.withValues(alpha: isAurora ? 0.22 : 0.12),
          palette.borderDark,
        ),
        inputGlassFill: palette.surfaceLowDark.withValues(
          alpha: isAurora ? 0.38 : 0.82,
        ),
        dialogGlassFill: palette.surfaceHighDark.withValues(
          alpha: isAurora ? 0.84 : 0.96,
        ),
        backdropTop: Color.alphaBlend(
          primaryAccent.withValues(alpha: isAurora ? 0.20 : 0.09),
          palette.canvasDark,
        ),
        backdropMid: Color.alphaBlend(
          orb2.withValues(alpha: isAurora ? 0.09 : 0.03),
          palette.canvasDark,
        ),
        backdropBottom: palette.canvasDark,
        orbPrimary: orb1.withValues(alpha: isAurora ? 0.20 : 0.09),
        orbSecondary: orb2.withValues(alpha: isAurora ? 0.16 : 0.07),
        orbAccent: orb3.withValues(alpha: isAurora ? 0.08 : 0.0),
      );
    }

    final lightFill = palette.cardSurfaceLight.withValues(
      alpha: isAurora ? 0.42 : 0.92,
    );
    final lightFillStrong = palette.cardSurfaceLight.withValues(
      alpha: isAurora ? 0.92 : 0.98,
    );
    return AppSurfaceTokens(
      surfaceStyle: style,
      preset: preset,
      glassFill: lightFill,
      glassFillStrong: lightFillStrong,
      glassBorder: isAurora
          ? Color.alphaBlend(
              Colors.white.withValues(alpha: 0.55),
              palette.borderStrongLight.withValues(alpha: 0.78),
            )
          : palette.borderStrongLight.withValues(alpha: 0.86),
      glassHighlightTop: palette.cardSurfaceLight.withValues(
        alpha: isAurora ? 0.70 : 0.98,
      ),
      glassHighlightBottom: Color.alphaBlend(
        palette.surfaceContainerLight.withValues(alpha: isAurora ? 0.22 : 0.30),
        lightFill,
      ),
      cardShadow: AppColors.shadowInk.withValues(alpha: isAurora ? 0.09 : 0.10),
      ambientGlow: primaryAccent.withValues(alpha: isAurora ? 0.12 : 0.06),
      subtleTint: primaryAccent.withValues(alpha: isAurora ? 0.10 : 0.06),
      navGlassFill: palette.cardSurfaceLight.withValues(
        alpha: isAurora ? 0.72 : 0.92,
      ),
      navGlassBorder: palette.borderStrongLight.withValues(
        alpha: isAurora ? 0.58 : 0.78,
      ),
      inputGlassFill: palette.cardSurfaceLight.withValues(
        alpha: isAurora ? 0.48 : 0.94,
      ),
      dialogGlassFill: palette.cardSurfaceLight.withValues(
        alpha: isAurora ? 0.88 : 0.98,
      ),
      backdropTop: Color.alphaBlend(
        primaryAccent.withValues(alpha: isAurora ? 0.10 : 0.05),
        palette.canvasLight,
      ),
      backdropMid: Color.alphaBlend(
        orb2.withValues(alpha: isAurora ? 0.05 : 0.02),
        palette.canvasLight,
      ),
      backdropBottom: palette.canvasLight,
      orbPrimary: orb1.withValues(alpha: isAurora ? 0.15 : 0.07),
      orbSecondary: orb2.withValues(alpha: isAurora ? 0.12 : 0.06),
      orbAccent: orb3.withValues(alpha: isAurora ? 0.06 : 0.0),
    );
  }

  static final AppSurfaceTokens light = AppSurfaceTokens.resolve(
    brightness: Brightness.light,
  );

  static final AppSurfaceTokens dark = AppSurfaceTokens.resolve(
    brightness: Brightness.dark,
  );

  final AppSurfaceStyle surfaceStyle;
  final AppThemePreset preset;
  final Color glassFill;
  final Color glassFillStrong;
  final Color glassBorder;
  final Color glassHighlightTop;
  final Color glassHighlightBottom;
  final Color cardShadow;
  final Color ambientGlow;
  final Color subtleTint;
  final Color navGlassFill;
  final Color navGlassBorder;
  final Color inputGlassFill;
  final Color dialogGlassFill;
  final Color backdropTop;
  final Color backdropMid;
  final Color backdropBottom;
  final Color orbPrimary;
  final Color orbSecondary;
  final Color orbAccent;

  Color get surfaceFill => glassFill;
  Color get surfaceFillStrong => glassFillStrong;
  Color get surfaceBorder => glassBorder;
  Color get navBarFill => navGlassFill;
  Color get navBarBorder => navGlassBorder;
  Color get inputFill => inputGlassFill;
  Color get dialogFill => dialogGlassFill;

  /// Uniform glass gradient for focal panels (glare-free).
  LinearGradient get glassGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [glassHighlightTop, glassFill, glassHighlightBottom],
    stops: const [0.0, 0.45, 1.0],
  );

  /// Uniform lightweight glass gradient for dense list rows (glare-free).
  LinearGradient get lightweightGlassGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [glassFillStrong, glassFillStrong],
    stops: const [0.0, 1.0],
  );

  @override
  AppSurfaceTokens copyWith({
    AppSurfaceStyle? surfaceStyle,
    AppThemePreset? preset,
    Color? glassFill,
    Color? glassFillStrong,
    Color? glassBorder,
    Color? glassHighlightTop,
    Color? glassHighlightBottom,
    Color? cardShadow,
    Color? ambientGlow,
    Color? subtleTint,
    Color? navGlassFill,
    Color? navGlassBorder,
    Color? inputGlassFill,
    Color? dialogGlassFill,
    Color? backdropTop,
    Color? backdropMid,
    Color? backdropBottom,
    Color? orbPrimary,
    Color? orbSecondary,
    Color? orbAccent,
  }) {
    return AppSurfaceTokens(
      surfaceStyle: surfaceStyle ?? this.surfaceStyle,
      preset: preset ?? this.preset,
      glassFill: glassFill ?? this.glassFill,
      glassFillStrong: glassFillStrong ?? this.glassFillStrong,
      glassBorder: glassBorder ?? this.glassBorder,
      glassHighlightTop: glassHighlightTop ?? this.glassHighlightTop,
      glassHighlightBottom: glassHighlightBottom ?? this.glassHighlightBottom,
      cardShadow: cardShadow ?? this.cardShadow,
      ambientGlow: ambientGlow ?? this.ambientGlow,
      subtleTint: subtleTint ?? this.subtleTint,
      navGlassFill: navGlassFill ?? this.navGlassFill,
      navGlassBorder: navGlassBorder ?? this.navGlassBorder,
      inputGlassFill: inputGlassFill ?? this.inputGlassFill,
      dialogGlassFill: dialogGlassFill ?? this.dialogGlassFill,
      backdropTop: backdropTop ?? this.backdropTop,
      backdropMid: backdropMid ?? this.backdropMid,
      backdropBottom: backdropBottom ?? this.backdropBottom,
      orbPrimary: orbPrimary ?? this.orbPrimary,
      orbSecondary: orbSecondary ?? this.orbSecondary,
      orbAccent: orbAccent ?? this.orbAccent,
    );
  }

  @override
  AppSurfaceTokens lerp(ThemeExtension<AppSurfaceTokens>? other, double t) {
    if (other is! AppSurfaceTokens) return this;
    return AppSurfaceTokens(
      surfaceStyle: t < 0.5 ? surfaceStyle : other.surfaceStyle,
      preset: t < 0.5 ? preset : other.preset,
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassFillStrong: Color.lerp(glassFillStrong, other.glassFillStrong, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      glassHighlightTop: Color.lerp(
        glassHighlightTop,
        other.glassHighlightTop,
        t,
      )!,
      glassHighlightBottom: Color.lerp(
        glassHighlightBottom,
        other.glassHighlightBottom,
        t,
      )!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
      ambientGlow: Color.lerp(ambientGlow, other.ambientGlow, t)!,
      subtleTint: Color.lerp(subtleTint, other.subtleTint, t)!,
      navGlassFill: Color.lerp(navGlassFill, other.navGlassFill, t)!,
      navGlassBorder: Color.lerp(navGlassBorder, other.navGlassBorder, t)!,
      inputGlassFill: Color.lerp(inputGlassFill, other.inputGlassFill, t)!,
      dialogGlassFill: Color.lerp(dialogGlassFill, other.dialogGlassFill, t)!,
      backdropTop: Color.lerp(backdropTop, other.backdropTop, t)!,
      backdropMid: Color.lerp(backdropMid, other.backdropMid, t)!,
      backdropBottom: Color.lerp(backdropBottom, other.backdropBottom, t)!,
      orbPrimary: Color.lerp(orbPrimary, other.orbPrimary, t)!,
      orbSecondary: Color.lerp(orbSecondary, other.orbSecondary, t)!,
      orbAccent: Color.lerp(orbAccent, other.orbAccent, t)!,
    );
  }
}

extension AppSemanticColorsX on BuildContext {
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.light;

  AppSurfaceTokens get surfaceTokens =>
      Theme.of(this).extension<AppSurfaceTokens>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? AppSurfaceTokens.dark
          : AppSurfaceTokens.light);

  AppPresetPalette get themePresetPalette =>
      AppPresetPalette.of(surfaceTokens.preset);

  /// [color] scaled cleanly with the active glass translucency so tinted cards
  /// match neighboring frosted/glass panels.
  Color glassTint(Color color) {
    final tokens = surfaceTokens;
    return color.withValues(alpha: color.a * tokens.glassFill.a);
  }
}
