import 'package:flutter/services.dart' show PredictiveBackEvent;
import 'package:material_ui/material_ui.dart';

/// StitchFlow's fast page transition for Android, Windows, Linux and web.
///
/// - Push: the new page fades in while rising 24dp, in 260 ms.
/// - Pop: the reverse, in 200 ms.
/// - The page underneath never moves (no secondary animation), so only one
///   page animates per frame. That halves the work compared with
///   [FadeForwardsPageTransitionsBuilder] (450 ms, both pages moving), which
///   matters with glass surfaces on both pages.
/// - Android predictive back: the system back gesture drives the same
///   animation with the finger, so the page underneath is previewed while
///   dragging, and the gesture can be cancelled.
final class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  static const Duration forward = Duration(milliseconds: 260);
  static const Duration reverse = Duration(milliseconds: 200);

  /// How far the page rises while it fades in.
  static const double riseDistance = 24;

  @override
  Duration get transitionDuration => forward;

  @override
  Duration get reverseTransitionDuration => reverse;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return _BackGestureListener(
      route: route,
      child: _AppPageTransition(
        animation: animation,
        // A finger-driven back gesture should track the finger exactly, not
        // follow an easing curve.
        linear: route.popGestureInProgress,
        child: child,
      ),
    );
  }
}

final class _AppPageTransition extends StatelessWidget {
  const _AppPageTransition({
    required this.animation,
    required this.linear,
    required this.child,
  });

  final Animation<double> animation;
  final bool linear;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Animation<double> eased = linear
        ? animation
        : CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
    final height = MediaQuery.sizeOf(context).height;
    final rise = height <= 0
        ? 0.0
        : AppPageTransitionsBuilder.riseDistance / height;
    return FadeTransition(
      opacity: eased,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(0, rise),
          end: Offset.zero,
        ).animate(eased),
        // The page paints once into its own layer; the transition only moves
        // and fades that layer.
        child: RepaintBoundary(child: child),
      ),
    );
  }
}

/// Connects the Android predictive back gesture to [route], using the same
/// public hooks as Flutter's `PredictiveBackPageTransitionsBuilder`. While
/// the gesture runs, the route's animation follows the finger.
final class _BackGestureListener extends StatefulWidget {
  const _BackGestureListener({required this.route, required this.child});

  final PageRoute<dynamic> route;
  final Widget child;

  @override
  State<_BackGestureListener> createState() => _BackGestureListenerState();
}

final class _BackGestureListenerState extends State<_BackGestureListener>
    with WidgetsBindingObserver {
  bool get _isEnabled =>
      widget.route.isCurrent && widget.route.popGestureEnabled;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    if (backEvent.isButtonEvent || !_isEnabled) return false;
    widget.route.handleStartBackGesture(progress: 1 - backEvent.progress);
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) {
    widget.route.handleUpdateBackGestureProgress(
      progress: 1 - backEvent.progress,
    );
  }

  @override
  void handleCancelBackGesture() => widget.route.handleCancelBackGesture();

  @override
  void handleCommitBackGesture() => widget.route.handleCommitBackGesture();

  @override
  Widget build(BuildContext context) => widget.child;
}
