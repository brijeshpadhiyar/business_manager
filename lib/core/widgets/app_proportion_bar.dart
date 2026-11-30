import 'dart:math' as math;

import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_motion.dart';
import 'package:business_manager/core/design_system/app_radius.dart';
import 'package:business_manager/core/design_system/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// A single weighted slice rendered inside [AppProportionBar].
@immutable
final class AppProportionSegment {
  const AppProportionSegment({
    required this.label,
    required this.value,
    required this.color,
    this.displayValue,
  });

  final String label;
  final num value;
  final Color color;
  final String? displayValue;
}

/// Zero-dependency horizontal stacked proportion bar with smooth animated
/// segment widths and optional wrapped legend pills.
final class AppProportionBar extends StatelessWidget {
  const AppProportionBar({
    super.key,
    required this.segments,
    this.height = 10,
    this.showLegend = true,
    this.emptyColor,
    this.semanticLabel,
  });

  final List<AppProportionSegment> segments;
  final double height;
  final bool showLegend;
  final Color? emptyColor;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final d = context.density;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final nonZero = segments.where((s) => s.value > 0).toList(growable: false);
    final total = nonZero.fold<double>(
      0,
      (sum, s) => sum + math.max(0.0, s.value.toDouble()),
    );
    final duration = AppMotion.duration(context, AppMotion.emphasized);
    final trackColor =
        emptyColor ?? colorScheme.surfaceContainerHighest.withValues(alpha: 0.7);

    final bar = TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: duration,
      curve: AppMotion.standardCurve,
      builder: (context, progress, _) {
        return ClipRRect(
          borderRadius: AppRadius.fullBorder,
          child: SizedBox(
            height: height,
            child: ColoredBox(
              color: trackColor,
              child: total <= 0
                  ? const SizedBox.expand()
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final maxW = constraints.maxWidth;
                        return Row(
                          children: [
                            for (var i = 0; i < nonZero.length; i++) ...[
                              if (i > 0) const SizedBox(width: 2),
                              () {
                                final seg = nonZero[i];
                                final fraction =
                                    (seg.value.toDouble() / total).clamp(
                                  0.0,
                                  1.0,
                                );
                                final gapTotal = (nonZero.length - 1) * 2.0;
                                final usableW = math.max(0.0, maxW - gapTotal);
                                final w = usableW * fraction * progress;
                                return Container(
                                  width: w,
                                  height: height,
                                  color: seg.color,
                                );
                              }(),
                            ],
                          ],
                        );
                      },
                    ),
            ),
          ),
        );
      },
    );

    final Widget result = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        bar,
        if (showLegend && segments.isNotEmpty) ...[
          SizedBox(height: d.xs + d.xxs),
          Wrap(
            spacing: d.md,
            runSpacing: d.xs,
            children: [
              for (final seg in segments)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: seg.color,
                        borderRadius: AppRadius.fullBorder,
                      ),
                    ),
                    SizedBox(width: d.xs),
                    Text(
                      seg.displayValue != null
                          ? '${seg.label}: ${seg.displayValue}'
                          : seg.label,
                      style: AppTypography.tabular(
                        (theme.textTheme.labelSmall ?? const TextStyle())
                            .copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ],
    );

    if (semanticLabel != null) {
      return Semantics(
        container: true,
        label: semanticLabel,
        child: result,
      );
    }
    return result;
  }
}
