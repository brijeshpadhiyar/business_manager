import 'dart:ui' show ImageFilter;

import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:business_manager/core/design_system/app_shadows.dart';
import 'package:g1455/g1455.dart';
import 'package:material_ui/material_ui.dart';

/// One piece of iOS-style Liquid Glass (single-pass backdrop refraction,
/// high-transparency optics, specular rim, and touch ripple) powered by
/// `g1455` (`GlassHost` + `GlassSurface` + `GlassAbove`).
///
/// - Chrome (`chrome`) and overlays (`overlay`) are lifted via [GlassAbove] so
///   they cleanly refract cards scrolling underneath them.
/// - Nested controls inside an outer glass panel ([isOnGlass]) use a clean
///   translucent stadium/rounded vibrancy tint and hairline border with zero
///   double-refraction or circular distortion artifacts.
final class AppLiquidGlass extends StatelessWidget {
  const AppLiquidGlass({
    super.key,
    required this.child,
    this.role = AppLiquidGlassRole.card,
    this.borderRadius = 0,
    this.fill,
    this.border,
    this.shadows = const [],
    this.ownLayer = true,
    this.grouped = false,
    this.useBackdropGroup = false,
    this.backdropKey,
    this.glow = false,
    this.stretch = false,
    this.oval = false,
    this.isCapsule = false,
    this.isScrollable = false,
    this.forceStandard = false,
  });

  final Widget child;
  final AppLiquidGlassRole role;

  /// Corner radius in logical pixels. `0` draws sharp corners (full-width bars).
  final double borderRadius;

  /// Optional custom semantic fill (e.g., primary/destructive CTAs or nested
  /// chips). Left `null` on standalone cards/chrome so `g1455`'s high-clarity
  /// `GlassFinish.tint` shines cleanly without double-tinting.
  final Color? fill;

  /// Optional border override when nested inside another glass surface.
  final BoxBorder? border;
  final List<BoxShadow> shadows;
  final bool ownLayer;
  final bool grouped;
  final bool useBackdropGroup;

  /// Kept for BackdropFilter compatibility on Modern Frosted Glass chrome.
  final BackdropKey? backdropKey;
  final bool glow;
  final bool stretch;

  /// Draws a true circle (`CircleBorder` / `BoxShape.circle`) for equal-sized
  /// circular icon buttons.
  final bool oval;

  /// Draws a pill/stadium capsule (`kGlassCapsule` / `BorderRadius.circular(999)`
  /// with `BoxShape.rectangle`) for horizontal pills such as chips and pill CTAs.
  final bool isCapsule;

  /// Retained for caller metadata. All Liquid Glass surfaces run full optical
  /// `GlassSurface` without fallback degradation.
  final bool isScrollable;
  final bool forceStandard;

  /// `true` when [context] already sits on Liquid Glass (inside a card,
  /// sheet, or dialog) so nested controls avoid stacking refraction.
  static bool isOnGlass(BuildContext context) =>
      _AppLiquidGlassMarker.isInside(context);

  /// `true` when a standalone control should draw its own `g1455` glass surface.
  static bool controlUsesGlass(BuildContext context) =>
      AppGlassQuality.resolve(context).enableLiquidContent &&
      !isOnGlass(context);

  @override
  Widget build(BuildContext context) {
    final quality = AppGlassQuality.resolve(context);
    final tokens = context.surfaceTokens;
    final insideGlass = _AppLiquidGlassMarker.isInside(context);

    final bool capsuleShape = isCapsule;
    final bool circleShape = oval && !capsuleShape;

    final BorderRadius g1455Radius = (capsuleShape || circleShape)
        ? kGlassCapsule
        : (borderRadius <= 0
              ? BorderRadius.zero
              : BorderRadius.circular(borderRadius));
    final BorderRadius? boxRadius = circleShape
        ? null
        : (capsuleShape
              ? BorderRadius.circular(999)
              : (borderRadius <= 0
                    ? BorderRadius.zero
                    : BorderRadius.circular(borderRadius)));

    if (insideGlass) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final isControl = role == AppLiquidGlassRole.control;
      final Color fallbackColor =
          fill ??
          (isControl
              ? tokens.inputGlassFill
              : AppGlassQuality.liquidFill(tokens.glassFill, role));
      final BoxBorder? resolvedBorder =
          border ??
          (isControl || role == AppLiquidGlassRole.card
              ? Border.all(
                  color: tokens.glassBorder.withValues(alpha: 0.78),
                  width: 0.9,
                )
              : null);
      return DecoratedBox(
        decoration: BoxDecoration(
          color: fill == null && isControl ? null : fallbackColor,
          gradient: fill == null && isControl
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.alphaBlend(
                      Colors.white.withValues(alpha: isDark ? 0.08 : 0.24),
                      tokens.inputGlassFill,
                    ),
                    tokens.inputGlassFill,
                  ],
                )
              : null,
          borderRadius: boxRadius,
          border: resolvedBorder,
          shape: circleShape ? BoxShape.circle : BoxShape.rectangle,
        ),
        child: child,
      );
    }

    final accent = Theme.of(context).colorScheme.primary;
    final sharpEdges = !capsuleShape && !circleShape && borderRadius <= 0;
    final baseFinish = quality.finishFor(
      role,
      accentTint: accent,
      sharpEdges: sharpEdges,
    );
    final GlassFinish effectiveFinish = fill == null
        ? baseFinish
        : GlassFinish(
            name: baseFinish.name,
            blurSigmaLogical: baseFinish.blurSigmaLogical,
            tint: Color.alphaBlend(
              fill!.withValues(alpha: (fill!.a * 0.38).clamp(0.12, 0.45)),
              baseFinish.tint,
            ),
            rim: baseFinish.rim,
            optics: baseFinish.optics,
          );

    final appShadows = AppShadows.of(context);
    final List<BoxShadow> calibratedShadows = shadows.isNotEmpty
        ? shadows
        : switch (role) {
            AppLiquidGlassRole.overlay => appShadows.surfaceOverlay(
              tokens.surfaceStyle,
            ),
            AppLiquidGlassRole.chrome => appShadows.surfaceChrome(
              tokens.surfaceStyle,
              floating: ownLayer,
            ),
            AppLiquidGlassRole.card => appShadows.surfaceCard(
              tokens.surfaceStyle,
            ),
            AppLiquidGlassRole.control => appShadows.surfaceControl(
              tokens.surfaceStyle,
            ),
          };

    final Widget markedChild = _AppLiquidGlassMarker(child: child);

    final Widget decoratedChild = (sharpEdges && border != null)
        ? DecoratedBox(
            decoration: BoxDecoration(border: border),
            position: DecorationPosition.foreground,
            child: markedChild,
          )
        : markedChild;

    Widget surface = GlassSurface(
      borderRadius: g1455Radius,
      finish: effectiveFinish,
      child: decoratedChild,
    );

    if (role == AppLiquidGlassRole.overlay) {
      surface = GlassAbove(lift: kGlassModalLift, child: surface);
    } else if (role == AppLiquidGlassRole.chrome) {
      surface = GlassAbove(lift: 1, child: surface);
    }

    if (calibratedShadows.isNotEmpty) {
      surface = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: boxRadius,
          shape: circleShape ? BoxShape.circle : BoxShape.rectangle,
          boxShadow: calibratedShadows,
        ),
        child: surface,
      );
    }

    return surface;
  }
}

/// Screen-level scope retained for compatibility with [AppGlassBackdrop]
/// (app-wide optics are provided by root [GlassHost]).
final class AppLiquidGlassScope extends StatelessWidget {
  const AppLiquidGlassScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Marks a subtree as already sitting on Liquid Glass.
final class _AppLiquidGlassMarker extends InheritedWidget {
  const _AppLiquidGlassMarker({required super.child});

  static bool isInside(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_AppLiquidGlassMarker>() != null;

  @override
  bool updateShouldNotify(_AppLiquidGlassMarker oldWidget) => false;
}

/// Glass shell for bars, sidebars, sheets, dialogs, pickers, and toasts:
/// everything floating above page content.
///
/// With `Liquid Glass` active, renders via `g1455` (`GlassSurface` +
/// `GlassAbove`) through [AppLiquidGlass]. Under `Modern Frosted Glass`,
/// renders a clipped frosted `BackdropFilter` + calibrated shadow layer.
final class AppChromeGlass extends StatelessWidget {
  const AppChromeGlass({
    super.key,
    required this.child,
    required this.fill,
    this.role = AppLiquidGlassRole.chrome,
    this.border,
    this.borderRadius,
    this.shadows = const [],
    this.backdropKey,
    this.enabled = true,
    this.floatsOverContent = true,
    this.blurActive = true,
    this.forceStandard = false,
  });

  final Widget child;
  final Color fill;
  final AppLiquidGlassRole role;

  /// Border drawn in Modern Frosted Glass; `g1455` draws its specular rim.
  final BoxBorder? border;
  final BorderRadius? borderRadius;
  final List<BoxShadow> shadows;

  /// Shares one backdrop copy with sibling BackdropFilter chrome in Modern Glass.
  final BackdropKey? backdropKey;

  /// `false` turns blur off (for example a hidden sidebar).
  final bool enabled;

  /// `true` when page content scrolls or sits underneath.
  final bool floatsOverContent;

  /// Frame-by-frame switch for the Modern Glass BackdropFilter path only.
  final bool blurActive;
  final bool forceStandard;

  @override
  Widget build(BuildContext context) {
    final quality = AppGlassQuality.resolve(context);
    final tokens = context.surfaceTokens;
    final resolvedShadows = shadows.isNotEmpty
        ? shadows
        : (role == AppLiquidGlassRole.overlay
              ? AppShadows.of(context).surfaceOverlay(tokens.surfaceStyle)
              : AppShadows.of(
                  context,
                ).surfaceChrome(tokens.surfaceStyle, floating: floatsOverContent));

    if (quality.enableLiquidShader && enabled) {
      return AppLiquidGlass(
        role: role,
        ownLayer: floatsOverContent,
        backdropKey: backdropKey,
        borderRadius: borderRadius?.topLeft.x ?? 0,
        fill: fill,
        border: border,
        shadows: resolvedShadows,
        child: child,
      );
    }

    final decorated = DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: borderRadius,
        border: border,
      ),
      child: child,
    );

    final filtered = BackdropFilter(
      filter: ImageFilter.blur(
        sigmaX: quality.chromeBlurSigma,
        sigmaY: quality.chromeBlurSigma,
      ),
      enabled: enabled && floatsOverContent && blurActive,
      backdropGroupKey: backdropKey,
      child: decorated,
    );
    final Widget clipped = borderRadius == null
        ? ClipRect(child: filtered)
        : ClipRRect(borderRadius: borderRadius!, child: filtered);
    if (resolvedShadows.isEmpty) return clipped;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: resolvedShadows,
      ),
      child: clipped,
    );
  }
}
