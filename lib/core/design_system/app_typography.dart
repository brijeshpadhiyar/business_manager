import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';

/// Material 3 typography pairing calibrated `NotoSansGujarati` (for Gujarati
/// locale and script fallback) with native platform UI Latin/numeral fonts
/// on English, Desktop, and Web.
abstract final class AppTypography {
  static const String fontFamily = 'NotoSansGujarati';
  static const List<String> fontFamilyFallback = <String>[
    'NotoSansGujarati',
    'Roboto',
    'sans-serif',
  ];

  static String fontFamilyForLocale(String? languageCode) {
    if (languageCode == 'gu') return fontFamily;
    // Keep deterministic bundled metrics inside flutter_test runs and
    // unit tests where WidgetsBinding may not be initialized.
    try {
      if (WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
        return fontFamily;
      }
    } on Object {
      return fontFamily;
    }
    if (kIsWeb) return 'sans-serif';
    return switch (defaultTargetPlatform) {
      TargetPlatform.windows => 'Segoe UI',
      TargetPlatform.macOS || TargetPlatform.iOS => '.AppleSystemUIFont',
      _ => 'Roboto',
    };
  }

  static TextStyle _style({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    String? resolvedFamily,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: resolvedFamily ?? fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      leadingDistribution: TextLeadingDistribution.even,
    );
  }

  static TextTheme buildTextTheme(
    ColorScheme colorScheme, {
    bool compact = false,
    String? languageCode,
  }) {
    final resolvedFamily = fontFamilyForLocale(languageCode);
    final base = compact
        ? TextTheme(
            displayLarge: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 26,
              fontWeight: FontWeight.w700,
              height: 1.30,
            ),
            displayMedium: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              height: 1.32,
            ),
            displaySmall: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 19,
              fontWeight: FontWeight.w700,
              height: 1.34,
            ),
            headlineLarge: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 19,
              fontWeight: FontWeight.w700,
              height: 1.34,
            ),
            headlineMedium: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 17.5,
              fontWeight: FontWeight.w700,
              height: 1.34,
            ),
            headlineSmall: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
            titleLarge: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              height: 1.36,
            ),
            titleMedium: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              height: 1.36,
            ),
            titleSmall: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.36,
            ),
            bodyLarge: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 13,
              fontWeight: FontWeight.w400,
              height: 1.40,
            ),
            bodyMedium: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 12.2,
              fontWeight: FontWeight.w400,
              height: 1.40,
            ),
            bodySmall: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 11,
              fontWeight: FontWeight.w400,
              height: 1.38,
            ),
            labelLarge: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.34,
            ),
            labelMedium: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 11,
              fontWeight: FontWeight.w500,
              height: 1.34,
            ),
            labelSmall: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 10.2,
              fontWeight: FontWeight.w500,
              height: 1.34,
            ),
          )
        : TextTheme(
            displayLarge: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 34,
              fontWeight: FontWeight.w700,
              height: 1.32,
            ),
            displayMedium: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 28,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
            displaySmall: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              height: 1.36,
            ),
            headlineLarge: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              height: 1.38,
            ),
            headlineMedium: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              height: 1.38,
            ),
            headlineSmall: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
            titleLarge: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 18,
              fontWeight: FontWeight.w600,
              height: 1.42,
            ),
            titleMedium: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              height: 1.42,
            ),
            titleSmall: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              height: 1.42,
            ),
            bodyLarge: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 15,
              fontWeight: FontWeight.w400,
              height: 1.5,
            ),
            bodyMedium: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 14,
              fontWeight: FontWeight.w400,
              height: 1.5,
            ),
            bodySmall: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
              height: 1.48,
            ),
            labelLarge: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
            labelMedium: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
            labelSmall: _style(
              resolvedFamily: resolvedFamily,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              height: 1.38,
            ),
          );

    return base.apply(
      bodyColor: colorScheme.onSurface,
      displayColor: colorScheme.onSurface,
    );
  }

  /// Applies tabular numerals so quantities, rates, and ledgers align vertically.
  static TextStyle tabular(TextStyle style) {
    return style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
  }
}
