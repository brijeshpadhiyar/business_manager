import 'dart:ui' show ImageFilter;

import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:material_ui/material_ui.dart';

/// One piece of iOS-style Liquid Glass (refraction, frost, glint, rim and
/// inner shadow), drawn by `liquid_glass_renderer`.
///
/// Callers use it only when `AppGlassQuality.enableLiquidShader` is `true`;
/// otherwise they keep their own BackdropFilter surface. On platforms without
/// Impeller + Flutter GPU (web, Windows, Linux) the package draws its
/// `FakeGlass` lookalike automatically.
///
/// Layers and cost:
/// - [ownLayer] `false` (cards, rows, controls): renders on the screen's shared
///   [AppLiquidGlassScope] layer, so every card on a screen shares one
///   backdrop copy. That layer paints its glass beneath the whole screen, which
///   is right for content that scrolls with the page.
/// - [ownLayer] `true` (bars, sheets, dialogs, toasts): samples whatever is
///   painted below it, so content scrolling under an app bar or tab bar is
///   refracted the way it is on iOS. Pass [useBackdropGroup] to share one copy
///   with the other chrome of the same screen.
/// - Glass inside glass is drawn as a plain tinted fill instead, following
///   Apple's guidance and keeping long lists in sheets to one backdrop copy.
final class AppLiquidGlass extends StatelessWidget {
  const AppLiquidGlass({
    super.key,
    required this.child,
    this.role = AppLiquidGlassRole.card,
    this.borderRadius = 0,
    this.fill,
    this.shadows = const [],
    this.ownLayer = false,
    this.useBackdropGroup = false,
    this.backdropKey,
    this.glow = false,
    this.stretch = false,
    this.oval = false,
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
  final bool ownLayer;
  final bool useBackdropGroup;

  /// Explicit shared backdrop for [ownLayer] glass (see [BackdropGroup]).
  final BackdropKey? backdropKey;

  /// Soft light that follows the finger, like iOS glass buttons.
  final bool glow;

  /// Squash-and-stretch while pressed and dragged. Only for controls that do
  /// not scroll (tab bars, buttons): on a list card it would fight scrolling.
  final bool stretch;

  /// Draws an oval/circle instead of a squircle (round icon buttons).
  final bool oval;

  /// `true` when [context] already sits on Liquid Glass (inside a card,
  /// sheet or dialog). Glass is not stacked on glass, so controls there keep
  /// their normal solid background.
  static bool isOnGlass(BuildContext context) =>
      _AppLiquidGlassMarker.isInside(context);

  /// `true` when a control at [context] should draw its own Liquid Glass.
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

    Widget content = child;
    if (fill != null) {
      content = DecoratedBox(
        decoration: BoxDecoration(
          color: AppGlassQuality.liquidFill(fill!, role),
        ),
        child: content,
      );
    }
    if (glow) {
      content = GlassGlow(
        glowColor: quality.brightness == Brightness.dark
            ? Colors.white.withValues(alpha: 0.10)
            : Colors.white.withValues(alpha: 0.28),
        child: content,
      );
    }
    content = _AppLiquidGlassMarker(child: content);

    final appearance = quality.liquidAppearance(context);
    final settings = quality.liquidSettings(role);
    Widget glass = ownLayer
        ? LiquidGlass.withOwnLayer(
            shape: shape,
            settings: settings,
            useBackdropGroup: useBackdropGroup,
            backdropKey: backdropKey,
            shadows: shadows,
            appearance: appearance,
            clipBehavior: Clip.antiAlias,
            child: content,
          )
        : LiquidGlass.auto(
            shape: shape,
            settings: settings,
            shadows: shadows,
            appearance: appearance,
            clipBehavior: Clip.antiAlias,
            child: content,
          );
    if (stretch && !quality.isCompact) {
      glass = LiquidStretch(child: glass);
    }
    return glass;
  }
}

/// Shared Liquid Glass layer for one screen. [AppGlassBackdrop] puts it
/// directly above the screen's canvas, so all cards and rows on the screen
/// refract the canvas through a single backdrop copy.
final class AppLiquidGlassScope extends StatelessWidget {
  const AppLiquidGlassScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final quality = AppGlassQuality.resolve(context);
    if (!quality.enableLiquidShader) return child;
    return LiquidGlassLayer(
      settings: quality.liquidSettings(AppLiquidGlassRole.card),
      defaultAppearance: quality.liquidAppearance(context),
      child: child,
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
/// With Liquid Glass on, it draws [AppLiquidGlass] on its own layer so the
/// content passing underneath is refracted. Otherwise it draws exactly the
/// frosted `BackdropFilter` + tinted fill the other surface styles use.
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
  /// headers, sheets, dialogs, toasts): the glass then takes its own layer
  /// so it refracts that content. `false` for chrome that sits beside the
  /// content (Scaffold app bars, sidebars, tab bars, sticky action bars):
  /// it shares the screen's [AppLiquidGlassScope] layer and costs no extra
  /// backdrop copy. On the BackdropFilter path it skips the blur entirely,
  /// because only the static canvas is behind it.
  final bool floatsOverContent;

  /// Frame-by-frame switch for the BackdropFilter path only (the widget tree
  /// stays the same, so nothing below loses state). A collapsing sliver
  /// header passes `false` until it is fully collapsed, because content only
  /// scrolls underneath it from then on.
  final bool blurActive;

  @override
  Widget build(BuildContext context) {
    final quality = AppGlassQuality.resolve(context);
    if (quality.enableLiquidShader && enabled) {
      return AppLiquidGlass(
        role: role,
        ownLayer: floatsOverContent,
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
        builder: (context, settled) => _buildFrosted(
          quality,
          decorated,
          blurActive && settled,
        ),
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
      // Chrome that sits beside the content (not over it) only ever has the
      // static canvas behind it: blurring a smooth gradient looks identical
      // to not blurring it, but still costs a full-size blur pass per frame.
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
    // Outside the clip, or the shadow would be cut away.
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
