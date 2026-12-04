import 'dart:ui';

import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:business_manager/core/design_system/app_motion.dart';
import 'package:business_manager/core/design_system/app_shadows.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:business_manager/core/widgets/app_liquid_glass.dart';
import 'package:material_ui/material_ui.dart';

/// Elevation mode for [AppGlassSurface] and [AppCard].
enum AppGlassStyle {
  /// Raised focal surface (`AppShadows.md`). Hero banners, KPI tiles, dialogs.
  /// Uses live frosted blur when glass mode is active.
  full,

  /// Resting surface (`AppShadows.sm`). Dense list rows and nested cards.
  /// Never runs per-row `BackdropFilter` readbacks so scrolling stays 120Hz.
  lightweight,
}

/// Adaptive StitchFlow surface with 3-tier Next-Gen Glass support:
/// - `Classic Solid`: opaque surface with crisp 1px border & layered shadow.
/// - `Modern Frosted Glass`: clean uniform translucent fill + `BackdropFilter`
///   on [AppGlassStyle.full] surfaces (zero blur on [AppGlassStyle.lightweight]).
/// - `Liquid Glass`: iOS-style refracting glass through [AppLiquidGlass] on
///   [AppGlassStyle.full] surfaces and on lightweight surfaces that do not
///   scroll. Lightweight cards inside a scroll view (list rows, cards on a
///   scrolling page) use a cheap frosted fill with a painted rim and glint:
///   the renderer draws at most 16 shapes per layer and re-renders the whole
///   layer on every scroll frame, so real shapes on every row both drop
///   glass on busy screens and miss the 120Hz frame budget.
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
    final isScrollable = isListItem || Scrollable.maybeOf(context) != null;
    final useLiquidShape = quality.enableLiquidContent && allowLiquidShape;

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
          elevated: elevated && isFull,
          isScrollable: isScrollable,
        );
        if (!focused && base.isEmpty) return null;
        return <BoxShadow>[
          ...base,
          if (focused) ...shadows.focus,
        ];
      }();

      final BoxDecoration boxDecoration = BoxDecoration(
        color: gradient == null ? resolvedColor : null,
        gradient: gradient,
        borderRadius: resolvedRadius,
        border: Border.all(color: activeBorder, width: focused ? 1.5 : 1),
        boxShadow: activeShadows,
      );

      Widget body;
      if (useLiquidShape) {
        body = AppLiquidGlass(
          role: AppLiquidGlassRole.card,
          borderRadius: resolvedRadius.topLeft.x,
          fill: gradient == null ? resolvedColor : null,
          shadows: const [],
          isScrollable: isScrollable,
          glow: onTap != null && !isScrollable,
          child: DecoratedBox(
            decoration: BoxDecoration(gradient: gradient?.withOpacity(0.55)),
            position: DecorationPosition.background,
            child: DecoratedBox(
              // The shader draws its own rim; only hover/focus add a ring.
              decoration: BoxDecoration(
                borderRadius: resolvedRadius,
                border: focused || hovered
                    ? Border.all(color: activeBorder, width: focused ? 1.5 : 1)
                    : null,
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
      } else if (quality.style == AppSurfaceStyle.liquidAurora) {
        // Painted Liquid look for scrolling rows: same fill and border as the
        // frosted path plus a soft top glint, with no shader or backdrop copy.
        body = DecoratedBox(
          decoration: boxDecoration,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: resolvedRadius,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.center,
                colors: [
                  Colors.white.withValues(
                    alpha: quality.brightness == Brightness.dark ? 0.06 : 0.16,
                  ),
                  Colors.white.withValues(alpha: 0),
                ],
              ),
            ),
            child: innerMaterial,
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
