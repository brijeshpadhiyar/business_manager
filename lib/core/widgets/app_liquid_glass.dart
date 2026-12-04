import 'dart:ui' show ImageFilter;

import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// One piece of iOS-style Liquid Glass (refraction, frost, glint, rim and
/// inner shadow), drawn by `liquid_glass_widgets`.
///
/// Callers use it when `AppGlassQuality.enableLiquidShader` is `true`;
/// otherwise they keep their `BackdropFilter` or solid surface.
///
/// Rendering paths:
/// - `AdaptiveGlass` automatically runs full multi-pass Impeller refraction at
///   [GlassQuality.premium] on Android/iOS/macOS and calibrated fragment
///   shaders (`LightweightLiquidGlass`) on Windows, Linux, and Web.
/// - Standalone surfaces default to `ownLayer: true` (or `grouped: true` inside
///   a local [AdaptiveLiquidGlassLayer]) so long lists and dense screens never
///   hit the 16-shape `LiquidGlassBlendGroup` ceiling.
/// - Glass inside glass sets [InheritedLiquidGlass.avoidsRefraction] so nested
///   controls draw a clean vibrancy tint instead of double-refracting.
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

  /// Corner radius of the squircle. `0` draws a plain rectangle (full-width
  /// bars and sidebars).
  final double borderRadius;

  /// Surface token colour (such as `glassFill`). It is thinned with
  /// [AppGlassQuality.liquidFill] so the refraction stays visible.
  final Color? fill;
  final List<BoxShadow> shadows;

  /// Whether this surface owns its compositing layer. Defaults to `true` unless
  /// [grouped] is explicitly `true` inside a local [AdaptiveLiquidGlassLayer].
  final bool ownLayer;

  /// Set `true` only inside a small local [AdaptiveLiquidGlassLayer] (max 16
  /// shapes) to blend sibling glass elements.
  final bool grouped;
  final bool useBackdropGroup;

  /// Kept for BackdropFilter compatibility on non-Liquid surface styles.
  final BackdropKey? backdropKey;

  /// Soft light that follows the finger, like iOS glass buttons.
  final bool glow;

  /// Enables interactive touch responsiveness on controls.
  final bool stretch;

  /// Draws an oval/circle instead of a squircle (round icon buttons).
  final bool oval;

  /// `true` when this surface sits inside a scrolling list/view, routing
  /// cards and controls to scroll-safe [GlassQuality.standard].
  final bool isScrollable;

  /// Forces lightweight [GlassQuality.standard] shader rendering (for example
  /// pinned headers directly below a collapsing toolbar).
  final bool forceStandard;

  /// `true` when [context] already sits on Liquid Glass (inside a card,
  /// sheet or dialog). Glass is not stacked on glass, so nested controls use a
  /// clean vibrancy fill.
  static bool isOnGlass(BuildContext context) =>
      _AppLiquidGlassMarker.isInside(context);

  /// `true` when a control at [context] should draw its own Liquid Glass
  /// shader (either standalone or via vibrancy inside a card).
  static bool controlUsesGlass(BuildContext context) =>
      AppGlassQuality.resolve(context).enableLiquidContent &&
      !isOnGlass(context);

  @override
  Widget build(BuildContext context) {
    final quality = AppGlassQuality.resolve(context);
    final insideGlass = _AppLiquidGlassMarker.isInside(context);

    final LiquidShape shape = oval
        ? const LiquidOval()
        : borderRadius <= 0
        ? const LiquidRoundedRectangle(borderRadius: 0)
        : LiquidRoundedSuperellipse(borderRadius: borderRadius);

    if (insideGlass) {
      final radius = oval
          ? null
          : BorderRadius.circular(borderRadius <= 0 ? 0 : borderRadius);
      return DecoratedBox(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: radius,
          shape: oval ? BoxShape.circle : BoxShape.rectangle,
        ),
        child: child,
      );
    }

    final accent = Theme.of(context).colorScheme.primary;
    final baseSettings = quality.liquidSettings(role, accentTint: accent);
    final effectiveShadows =
        quality.brightness == Brightness.light &&
            !isScrollable &&
            !forceStandard &&
            (role == AppLiquidGlassRole.overlay ||
                (role == AppLiquidGlassRole.chrome && ownLayer))
        ? shadows
        : const <BoxShadow>[];
    final settings = effectiveShadows.isEmpty
        ? baseSettings
        : baseSettings.copyWith(shadow: effectiveShadows);
    final widgetQuality = quality.glassQualityFor(
      role: role,
      isScrollable: isScrollable,
      forceStandard: forceStandard,
    );

    Widget content = child;
    if (fill != null) {
      content = DecoratedBox(
        decoration: BoxDecoration(
          color: AppGlassQuality.liquidFill(fill!, role),
        ),
        child: content,
      );
    }
    if (glow && widgetQuality == GlassQuality.premium) {
      content = GlassGlow(
        glowColor: quality.brightness == Brightness.dark
            ? Colors.white.withValues(alpha: 0.12)
            : Colors.white.withValues(alpha: 0.30),
        child: content,
      );
    }

    // Propagate both our own marker and liquid_glass_widgets's native
    // avoidsRefraction flag so nested Glass* controls use _VibrancyFill
    // instead of double-refracting.
    content = _AppLiquidGlassMarker(
      child: GlassIsolationScope(
        isolated: false,
        defaultQuality: widgetQuality,
        child: InheritedLiquidGlass(
          settings: settings,
          quality: widgetQuality,
          isBlurProvidedByAncestor: true,
          avoidsRefraction: role != AppLiquidGlassRole.control,
          child: content,
        ),
      ),
    );

    final bool effectiveOwnLayer =
        (grouped || widgetQuality == GlassQuality.standard) ? false : ownLayer;

    final Widget glass = AdaptiveGlass(
      shape: shape,
      settings: settings,
      quality: widgetQuality,
      useOwnLayer: effectiveOwnLayer,
      allowElevation:
          role == AppLiquidGlassRole.control ||
          role == AppLiquidGlassRole.overlay,
      glowIntensity: glow ? 0.65 : 0.0,
      isInteractive: glow || stretch,
      clipBehavior: Clip.antiAlias,
      child: content,
    );

    if (useBackdropGroup) {
      return GlassBackdropGroup(child: glass);
    }
    return glass;
  }
}

/// Screen-level Liquid Glass theme & quality scope.
///
/// Provides [GlassTheme] + [InheritedLiquidGlass] for the screen without
/// forcing all scrolling list cards into a single 16-shape
/// [LiquidGlassBlendGroup].
final class AppLiquidGlassScope extends StatelessWidget {
  const AppLiquidGlassScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final quality = AppGlassQuality.resolve(context);
    if (!quality.enableLiquidShader) return child;
    final accent = Theme.of(context).colorScheme.primary;
    final settings = quality.liquidSettings(
      AppLiquidGlassRole.card,
      accentTint: accent,
    );
    final widgetQuality = quality.glassQuality;
    return GlassIsolationScope(
      isolated: false,
      defaultQuality: widgetQuality,
      child: InheritedLiquidGlass(
        settings: settings,
        quality: widgetQuality,
        isBlurProvidedByAncestor: false,
        avoidsRefraction: false,
        hasExplicitSettings: true,
        hasExplicitQuality: true,
        child: child,
      ),
    );
  }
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
/// With Liquid Glass on, it draws [AppLiquidGlass] through `liquid_glass_widgets`
/// (`AdaptiveGlass`) so content passing underneath is refracted. Otherwise it
/// draws the frosted `BackdropFilter` + tinted fill used by Modern Glass.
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

  /// Only used by the BackdropFilter path; Liquid Glass draws its own rim.
  final BoxBorder? border;
  final BorderRadius? borderRadius;
  final List<BoxShadow> shadows;

  /// Shares one backdrop copy with the other chrome of the same screen.
  final BackdropKey? backdropKey;

  /// `false` turns the blur off (for example a hidden sidebar).
  final bool enabled;

  /// `true` when page content can scroll or sit underneath (pinned sliver
  /// headers, sheets, dialogs, toasts).
  final bool floatsOverContent;

  /// Frame-by-frame switch for the BackdropFilter path only.
  final bool blurActive;

  /// Forces scroll-safe [GlassQuality.standard] shader rendering.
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
    // Sheets and dialogs: blurring while they slide in re-samples the whole
    // backdrop every frame. Show the frosted fill while the route animates
    // and switch the blur on once it has settled (one frame later).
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

/// Rebuilds only when [animation] starts or stops (not on every tick), with
/// `settled == true` while it rests at its end.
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
