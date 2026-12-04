import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Helpers that keep heavy work out of page transitions.
///
/// A page transition only stays smooth if nothing else runs in the same
/// frames. Loading data the moment a page is pushed (or reloading a list the
/// moment the user taps back) lands its rebuild in the middle of the
/// animation. These helpers wait until the animation has finished.

/// Completes when the route containing [context] has finished animating in.
///
/// Completes right after the current frame when there is no route, the route
/// is already fully shown (initial routes, tab roots), or the route is being
/// removed.
///
/// Safe to call from a provider's `create` callback or `initState`: the route
/// is looked up after the current frame, never during that callback (where
/// `ModalRoute.of` is not allowed to register a dependency).
Future<void> waitForRouteSettled(BuildContext context) {
  final completer = Completer<void>();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted) {
      completer.complete();
      return;
    }
    final route = ModalRoute.of(context);
    _whenAnimationRests(
      route?.animation,
      AnimationStatus.completed,
    ).then((_) => completer.complete());
  });
  // Make sure a frame (and with it the callback) is coming even when the
  // app is otherwise idle.
  WidgetsBinding.instance.scheduleFrame();
  return completer.future;
}

/// Pushes [location] and completes with its result once the pushed page has
/// finished its **pop** animation, so a reload that follows (for example
/// `cubit.load()`) never rebuilds a list underneath the closing page.
///
/// `context.push` alone completes when the pop *starts*.
Future<T?> pushThenSettle<T extends Object?>(
  BuildContext context,
  String location, {
  Object? extra,
}) async {
  final route = ModalRoute.of(context);
  final result = await context.push<T>(location, extra: extra);
  // While the pushed page closes, this route's secondary animation runs
  // from 1 back to 0.
  await _whenAnimationRests(
    route?.secondaryAnimation,
    AnimationStatus.dismissed,
  );
  return result;
}

Future<void> _whenAnimationRests(
  Animation<double>? animation,
  AnimationStatus target,
) {
  if (animation == null || animation.status == target) {
    return Future<void>.value();
  }
  if (!animation.isAnimating) {
    // Not moving and not at the target (for example a route that is being
    // removed): nothing to wait for.
    return Future<void>.value();
  }
  final completer = Completer<void>();
  late final AnimationStatusListener listener;
  listener = (status) {
    if (status == target || !animation.isAnimating) {
      animation.removeStatusListener(listener);
      if (!completer.isCompleted) completer.complete();
    }
  };
  animation.addStatusListener(listener);
  return completer.future;
}
