import 'dart:ui' show ImageFilter;

import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:business_manager/core/design_system/app_shadows.dart';
import 'package:g1455/g1455.dart';
import 'package:material_ui/material_ui.dart';

/// One piece of iOS-style Liquid Glass (single-pass backdrop refraction,
/// calibrated blur, surface tint, and sub-pixel specular rim) powered by
/// `g1455` (`GlassHost` + `GlassSurface` + `GlassAbove`).
///
/// Rendering paths:
/// - Floating chrome, overlays, interactive controls, and non-scrollable focal
///   cards render via `g1455`'s [GlassSurface] sampling the single app-wide
///   `GlassHost` capture pass.
/// - Repeating scrollable cards and controls (`isScrollable` or
///   `forceStandard`) automatically switch to crisp, zero-shadow translucent
///   glass panels so 120Hz scrolling stays silky with zero smearing.
/// - Nested glass inside another glass panel ([isOnGlass]) renders a clean
///   vibrancy tint instead of double-refracting.
final class AppLiquidGlass extends StatelessWidget {
  const AppLiquidGlass({
    super.key,
    required this.child,
    this.role = AppLiquidGlassRole.card,
    this.borderRadius = 0,
    this.fill,
    this.shadows = const [],
    this.ownLayer = true,
    this.grouped = false,
    this.useBackdropGroup = false,
    this.backdropKey,
    this.glow = false,
    this.stretch = false,
    this.oval = false,
    this.isScrollable = false,
    this.forceStandard = false,
  });

  final Widget child;
  final AppLiquidGlassRole role;

  /// Corner radius in logical pixels. `0` draws sharp corners (full-width bars).
  final double borderRadius;

  /// Surface token fill (mixed subtly over the glass finish or painted cleanly
  /// on scroll-safe / nested panels).
  final Color? fill;
  final List<BoxShadow> shadows;
  final bool ownLayer;
  final bool grouped;
  final bool useBackdropGroup;

  /// Kept for BackdropFilter compatibility on non-Liquid surface styles.
  final BackdropKey? backdropKey;
  final bool glow;
  final bool stretch;

  /// Draws a pill/capsule shape (`kGlassCapsule`) for round or stadium buttons.
  final bool oval;

  /// `true` when this surface sits inside a scrolling feed, keeping repeating
  /// list rows shadow-free and capture-free for 120Hz fluidity.
  final bool isScrollable;

  /// Routes pinned scroll-adjacent bars cleanly through translucent/frosted
  /// rendering without excessive capture passes.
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
    final resolvedRadius = oval
        ? kGlassCapsule
        : (borderRadius <= 0
              ? BorderRadius.zero
              : BorderRadius.circular(borderRadius));
    final shapeRadius = oval
        ? BorderRadius.circular(999)
        : (borderRadius <= 0
              ? BorderRadius.zero
              : BorderRadius.circular(borderRadius));

    if (insideGlass) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: fill ?? AppGlassQuality.liquidFill(tokens.glassFill, role),
          borderRadius: oval ? null : shapeRadius,
          shape: oval ? BoxShape.circle : BoxShape.rectangle,
        ),
        child: child,
      );
    }

    final useLiveSurface = quality.usesLiveGlassFor(
      role: role,
      isScrollable: isScrollable,
      forceStandard: forceStandard,
    );

    if (!useLiveSurface) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: fill ?? tokens.glassFillStrong,
          borderRadius: oval ? null : shapeRadius,
          shape: oval ? BoxShape.circle : BoxShape.rectangle,
          border: Border.all(color: tokens.glassBorder),
        ),
        child: child,
      );
    }

    final accent = Theme.of(context).colorScheme.primary;
    final finish = quality.finishFor(role, accentTint: accent);
    final appShadows = AppShadows.of(context);
    final List<BoxShadow> calibratedShadows = switch (role) {
      AppLiquidGlassRole.overlay =>
        shadows.isNotEmpty
            ? shadows
            : appShadows.surfaceOverlay(tokens.surfaceStyle),
      AppLiquidGlassRole.chrome =>
        shadows.isNotEmpty
            ? shadows
            : appShadows.surfaceChrome(tokens.surfaceStyle, floating: ownLayer),
      AppLiquidGlassRole.card => const <BoxShadow>[],
      AppLiquidGlassRole.control => const <BoxShadow>[],
    };

    Widget content = child;
    if (fill != null) {
      content = DecoratedBox(
        decoration: BoxDecoration(
          color: AppGlassQuality.liquidFill(fill!, role),
        ),
        child: content,
      );
    }
    content = _AppLiquidGlassMarker(child: content);

    Widget surface = GlassSurface(
      borderRadius: resolvedRadius,
      finish: finish,
      ripple: glow ? const GlassRipple() : null,
      child: content,
    );

    if (role == AppLiquidGlassRole.overlay) {
      surface = GlassAbove(lift: kGlassModalLift, child: surface);
    } else if (role == AppLiquidGlassRole.chrome) {
      surface = GlassAbove(lift: 1, child: surface);
    }

    if (calibratedShadows.isNotEmpty) {
      surface = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shapeRadius,
          boxShadow: calibratedShadows,
        ),
        child: surface,
      );
    }

    return surface;
  }
}

/// Screen-level Liquid Glass marker scope retained for API compatibility with
/// [AppGlassBackdrop] (global optics are driven by root [GlassHost]).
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

/// Glass for bars, sidebars, sheets, dialogs and toasts: everything that
/// floats over content instead of scrolling with it.
///
/// With Liquid Glass on, delegates to `g1455` (`GlassSurface` + `GlassAbove`)
/// via [AppLiquidGlass]. Otherwise draws the crisp frosted `BackdropFilter` +
/// calibrated shadows used by Modern Glass and Classic Solid.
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

  /// Only used by the BackdropFilter/solid paths; `g1455` draws its own rim.
  final BoxBorder? border;
  final BorderRadius? borderRadius;
  final List<BoxShadow> shadows;

  /// Shares one backdrop copy with sibling BackdropFilter chrome when non-Liquid.
  final BackdropKey? backdropKey;

  /// `false` turns the blur off (for example a hidden sidebar).
  final bool enabled;

  /// `true` when page content can scroll or sit underneath.
  final bool floatsOverContent;

  /// Frame-by-frame switch for the BackdropFilter path only.
  final bool blurActive;

  /// Draws scroll-adjacent chrome as a crisp translucent bar when `true`.
  final bool forceStandard;

  @override
  Widget build(BuildContext context) {
    final quality = AppGlassQuality.resolve(context);
    if (quality.enableLiquidShader && enabled) {
      return AppLiquidGlass(
        role: role,
        ownLayer: !forceStandard,
        forceStandard: forceStandard,
        backdropKey: backdropKey,
        borderRadius: borderRadius?.topLeft.x ?? 0,
        fill: fill,
        shadows: shadows,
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
    final route = role == AppLiquidGlassRole.overlay
        ? ModalRoute.of(context)
        : null;
    if (route != null && route.animation != null) {
      return _RouteStatusBuilder(
        animation: route.animation!,
        builder: (context, settled) =>
            _buildFrosted(quality, decorated, blurActive && settled),
      );
    }
    return _buildFrosted(quality, decorated, blurActive);
  }

  Widget _buildFrosted(
    AppGlassQuality quality,
    Widget decorated,
    bool blurActive,
  ) {
    final filtered = BackdropFilter(
      filter: ImageFilter.blur(
        sigmaX: quality.chromeBlurSigma,
        sigmaY: quality.chromeBlurSigma,
      ),
      enabled:
          enabled &&
          floatsOverContent &&
          blurActive &&
          quality.enableBackdropBlur,
      backdropGroupKey: backdropKey,
      child: decorated,
    );
    final Widget clipped = borderRadius == null
        ? ClipRect(child: filtered)
        : ClipRRect(borderRadius: borderRadius!, child: filtered);
    if (shadows.isEmpty) return clipped;
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: borderRadius, boxShadow: shadows),
      child: clipped,
    );
  }
}

/// Rebuilds only when [animation] starts or stops, enabling blur once the route
/// settles in Modern Glass mode.
final class _RouteStatusBuilder extends StatefulWidget {
  const _RouteStatusBuilder({required this.animation, required this.builder});

  final Animation<double> animation;
  final Widget Function(BuildContext context, bool settled) builder;

  @override
  State<_RouteStatusBuilder> createState() => _RouteStatusBuilderState();
}

final class _RouteStatusBuilderState extends State<_RouteStatusBuilder> {
  bool get _settled => widget.animation.status == AnimationStatus.completed;

  @override
  void initState() {
    super.initState();
    widget.animation.addStatusListener(_onStatus);
  }

  @override
  void didUpdateWidget(_RouteStatusBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      oldWidget.animation.removeStatusListener(_onStatus);
      widget.animation.addStatusListener(_onStatus);
    }
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_onStatus);
    super.dispose();
  }

  void _onStatus(AnimationStatus _) {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _settled);
}
