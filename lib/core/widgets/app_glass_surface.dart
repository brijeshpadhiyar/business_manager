import 'dart:ui';

import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:business_manager/core/design_system/app_motion.dart';
import 'package:business_manager/core/design_system/app_shadows.dart';
import 'package:business_manager/core/widgets/app_liquid_glass.dart';
import 'package:material_ui/material_ui.dart';

/// Elevation mode for [AppGlassSurface] and [AppCard].
enum AppGlassStyle {
  /// Raised focal surface (`AppShadows.md`). Hero banners, KPI tiles, dialogs.
  /// Uses live frosted blur under `Modern Frosted Glass` and `g1455` optics
  /// under `Liquid Glass`.
  full,

  /// Resting card surface (`AppShadows.sm`). Smooth 120Hz scrolling cards and
  /// nested panels.
  lightweight,
}

/// StitchFlow's unified glass surface across both surface styles:
/// - `Modern Frosted Glass`: uniform translucent fill + clipped `BackdropFilter`
///   on [AppGlassStyle.full] surfaces + multi-layer optical shadows.
/// - `Liquid Glass`: full `g1455` [GlassSurface] optical refraction, high
///   transparency, calibrated rims, and [AppShadows] depth across every card
///   (with zero theme/scroll fallbacks).
final class AppGlassSurface extends StatelessWidget {
  const AppGlassSurface({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
    this.blurSigma = 14,
    this.glassStyle = AppGlassStyle.full,
    this.tintColor,
    this.borderColor,
    this.gradient,
    this.elevated = true,
    this.onTap,
    this.enablePressScale = true,
    this.isolateRepaintBoundary,
    this.backdropKey,
    this.allowLiquidShape = true,
    this.isListItem = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final double blurSigma;
  final AppGlassStyle glassStyle;
  final Color? tintColor;
  final Color? borderColor;
  final Gradient? gradient;
  final bool elevated;
  final VoidCallback? onTap;
  final bool enablePressScale;
  final bool? isolateRepaintBoundary;
  final BackdropKey? backdropKey;

  /// `false` forces the cheap painted-glass path in Liquid Glass mode, even
  /// outside a scroll view.
  final bool allowLiquidShape;

  /// `true` for dense list cards so they always use the scroll-safe shader.
  final bool isListItem;

  @override
  Widget build(BuildContext context) {
    final d = context.density;
    final resolvedPadding = padding ?? d.cardPadding;
    final resolvedRadius = borderRadius ?? d.radiusLgBorder;
    final tokens = context.surfaceTokens;
    final shadows = AppShadows.of(context);
    final quality = AppGlassQuality.resolve(context);
    final isFull = glassStyle == AppGlassStyle.full;
    final useRepaintBoundary = isolateRepaintBoundary ?? false;
    final useLiquidShape = quality.enableLiquidContent;

    final useRealBlur =
        isFull &&
        quality.enableBackdropBlur &&
        quality.cardBlurSigma > 0 &&
        blurSigma > 0;
    final effectiveSigma = useRealBlur
        ? blurSigma.clamp(0.0, quality.cardBlurSigma).toDouble()
        : 0.0;

    final Widget innerMaterial = onTap != null
        ? Material(
            type: MaterialType.transparency,
            borderRadius: resolvedRadius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              borderRadius: resolvedRadius,
              child: Padding(padding: resolvedPadding, child: child),
            ),
          )
        : Material(
            type: MaterialType.transparency,
            borderRadius: resolvedRadius,
            child: Padding(padding: resolvedPadding, child: child),
          );

    final resolvedColor =
        tintColor ?? (isFull ? tokens.glassFill : tokens.glassFillStrong);
    final baseBorderColor =
        borderColor ?? (isFull ? tokens.glassBorder : tokens.surfaceBorder);

    Widget buildSurface({required bool hovered, required bool focused}) {
      final colorScheme = Theme.of(context).colorScheme;
      final activeBorder = focused
          ? colorScheme.primary
          : hovered
          ? Color.lerp(baseBorderColor, colorScheme.primary, 0.45)!
          : baseBorderColor;
      final List<BoxShadow>? activeShadows = () {
        final base = shadows.surfaceCard(
          tokens.surfaceStyle,
          elevated: elevated && !isListItem,
        );
        if (!focused && base.isEmpty) return null;
        return <BoxShadow>[
          ...base,
          if (focused) ...shadows.focus,
        ];
      }();

      final isDark = Theme.of(context).brightness == Brightness.dark;
      final Gradient? resolvedGradient =
          gradient ?? (tintColor == null ? tokens.glassGradient : null);

      final BoxDecoration boxDecoration = BoxDecoration(
        color: resolvedGradient == null ? resolvedColor : null,
        gradient: resolvedGradient,
        borderRadius: resolvedRadius,
        border: Border.all(color: activeBorder, width: focused ? 1.5 : 1),
        boxShadow: activeShadows,
      );

      Widget body;
      if (useLiquidShape) {
        final Gradient liquidSheen =
            gradient?.withOpacity(0.55) ??
            LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withValues(alpha: isDark ? 0.08 : 0.28),
                Colors.transparent,
              ],
              stops: const [0.0, 0.42],
            );
        body = AppLiquidGlass(
          role: AppLiquidGlassRole.card,
          borderRadius: resolvedRadius.topLeft.x,
          fill: gradient == null && tintColor == null ? null : resolvedColor,
          shadows: activeShadows ?? const [],
          glow: onTap != null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: resolvedRadius,
              gradient: liquidSheen,
            ),
            position: DecorationPosition.background,
            child: DecoratedBox(
              // The shader draws its own rim; add a subtle specular edge + hover/focus ring.
              decoration: BoxDecoration(
                borderRadius: resolvedRadius,
                border: Border.all(
                  color: focused || hovered
                      ? activeBorder
                      : tokens.glassBorder.withValues(
                          alpha: isDark ? 0.45 : 0.60,
                        ),
                  width: focused ? 1.5 : 0.9,
                ),
              ),
              position: DecorationPosition.foreground,
              child: innerMaterial,
            ),
          ),
        );
      } else if (useRealBlur) {
        body = DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: resolvedRadius,
            boxShadow: activeShadows,
          ),
          child: ClipRRect(
            borderRadius: resolvedRadius,
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: effectiveSigma,
                sigmaY: effectiveSigma,
              ),
              backdropGroupKey: backdropKey,
              child: DecoratedBox(
                decoration: boxDecoration.copyWith(boxShadow: const []),
                child: innerMaterial,
              ),
            ),
          ),
        );
      } else {
        body = DecoratedBox(decoration: boxDecoration, child: innerMaterial);
      }

      if (useRepaintBoundary) {
        body = RepaintBoundary(child: body);
      }
      if (onTap != null && enablePressScale) {
        body = AppPressable(pressedScale: 0.982, child: body);
      }
      return body;
    }

    if (onTap == null) {
      return buildSurface(hovered: false, focused: false);
    }

    return _InteractiveGlassDecorator(
      builder: (hovered, focused) =>
          buildSurface(hovered: hovered, focused: focused),
    );
  }
}

final class _InteractiveGlassDecorator extends StatefulWidget {
  const _InteractiveGlassDecorator({required this.builder});

  final Widget Function(bool hovered, bool focused) builder;

  @override
  State<_InteractiveGlassDecorator> createState() =>
      _InteractiveGlassDecoratorState();
}

final class _InteractiveGlassDecoratorState
    extends State<_InteractiveGlassDecorator> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return FocusableActionDetector(
      onShowHoverHighlight: (v) {
        if (_hovered != v) setState(() => _hovered = v);
      },
      onShowFocusHighlight: (v) {
        if (_focused != v) setState(() => _focused = v);
      },
      child: widget.builder(_hovered, _focused),
    );
  }
}
