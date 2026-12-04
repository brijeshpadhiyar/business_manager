import 'package:business_manager/core/theme/glass_performance_cubit.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Decides from real frame timings whether the device keeps up with the
/// current glass tier. Pure logic, so it can be tested with fake timings.
///
/// Frames are judged in batches of [batchSize] produced frames (idle time
/// produces no frames, so an idle app never counts as slow). A frame is slow
/// when its build or raster time is over the frame budget of the display's
/// refresh rate (8.3 ms at 120Hz). A batch with more than [slowRatio] slow
/// frames is reported.
final class SlowFrameDetector {
  SlowFrameDetector({
    required this.budget,
    this.batchSize = 120,
    this.slowRatio = 0.15,
  });

  final Duration budget;
  final int batchSize;
  final double slowRatio;

  int _frames = 0;
  int _slow = 0;

  /// Adds frames; returns `true` when a finished batch was too slow.
  bool add(Iterable<Duration> buildTimes, Iterable<Duration> rasterTimes) {
    final builds = buildTimes.iterator;
    final rasters = rasterTimes.iterator;
    var tooSlow = false;
    while (builds.moveNext() && rasters.moveNext()) {
      _frames++;
      if (builds.current > budget || rasters.current > budget) _slow++;
      if (_frames >= batchSize) {
        if (_slow / _frames > slowRatio) tooSlow = true;
        reset();
      }
    }
    return tooSlow;
  }

  void reset() {
    _frames = 0;
    _slow = 0;
  }
}

/// Watches frame timings while glass quality is on Auto and lowers the
/// tier one step when frames keep missing the display's budget.
///
/// Off in debug builds (debug frames are always slow) and during the first
/// seconds after start or after a tier change, while shaders warm up.
final class GlassFrameMonitor extends StatefulWidget {
  const GlassFrameMonitor({
    super.key,
    required this.cubit,
    required this.glassEnabled,
    this.allowAutoDowngrade = true,
    required this.child,
  });

  final GlassPerformanceCubit cubit;

  /// `false` for Classic Solid: there is no glass work to lower.
  final bool glassEnabled;

  /// `false` when Liquid Glass is active so Auto keeps high-resolution
  /// Liquid Glass enabled unless the user picks Balanced or Performance.
  final bool allowAutoDowngrade;
  final Widget child;

  @override
  State<GlassFrameMonitor> createState() => _GlassFrameMonitorState();
}

final class _GlassFrameMonitorState extends State<GlassFrameMonitor> {
  static const Duration _warmUp = Duration(seconds: 5);

  SlowFrameDetector? _detector;
  DateTime _ignoreUntil = DateTime.now().add(_warmUp);
  bool _listening = false;

  bool get _shouldListen {
    if (kDebugMode || !widget.glassEnabled || !widget.allowAutoDowngrade) {
      return false;
    }
    final state = widget.cubit.state;
    return state.preference == AppGlassPerformance.auto &&
        state.autoTier != AppGlassTier.performance;
  }

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(GlassFrameMonitor oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (_shouldListen && !_listening) {
      SchedulerBinding.instance.addTimingsCallback(_onTimings);
      _listening = true;
      _ignoreUntil = DateTime.now().add(_warmUp);
    } else if (!_shouldListen && _listening) {
      SchedulerBinding.instance.removeTimingsCallback(_onTimings);
      _listening = false;
      _detector = null;
    }
  }

  SlowFrameDetector _detectorForDisplay() {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    final hz = views.isEmpty ? 60.0 : views.first.display.refreshRate;
    final safeHz = hz.isFinite && hz >= 30 ? hz : 60.0;
    return SlowFrameDetector(
      budget: Duration(microseconds: (1000000 / safeHz).round()),
    );
  }

  void _onTimings(List<FrameTiming> timings) {
    if (!mounted || !_shouldListen) return;
    if (DateTime.now().isBefore(_ignoreUntil)) return;
    final detector = _detector ??= _detectorForDisplay();
    final tooSlow = detector.add(
      timings.map((t) => t.buildDuration),
      timings.map((t) => t.rasterDuration),
    );
    if (!tooSlow) return;
    widget.cubit.lowerAutoTier().then((lowered) {
      if (!mounted) return;
      if (lowered) {
        // Give the lighter tier time to settle before judging it.
        _ignoreUntil = DateTime.now().add(_warmUp);
        _detector = null;
      }
      _sync();
    });
  }

  @override
  void dispose() {
    if (_listening) {
      SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
