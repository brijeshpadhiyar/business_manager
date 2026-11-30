import 'dart:math' as math;

import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_motion.dart';
import 'package:business_manager/core/design_system/app_radius.dart';
import 'package:business_manager/core/design_system/app_spacing.dart';
import 'package:business_manager/core/design_system/app_typography.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/reports/domain/entities/advanced_report_entities.dart';
import 'package:material_ui/material_ui.dart';

/// Lightweight zero-dependency StitchFlow dual-bar trend chart (`Issued` vs
/// `Good Returned`) rendered with `CustomPainter`, supporting tap/drag bucket
/// inspection, reduced-motion-aware entrance animation, Light & Dark themes,
/// and 360dp layouts.
final class ReportTrendChart extends StatefulWidget {
  const ReportTrendChart({
    super.key,
    required this.points,
    required this.issuedLabel,
    required this.goodReturnedLabel,
    this.height = 184,
  });

  final List<ProductionTrendPoint> points;
  final String issuedLabel;
  final String goodReturnedLabel;
  final double height;

  @override
  State<ReportTrendChart> createState() => _ReportTrendChartState();
}

final class _ReportTrendChartState extends State<ReportTrendChart> {
  int? _selectedIndex;

  static const double _leftPad = 36;
  static const double _rightPad = 8;

  void _selectAt(double localX, double totalWidth, int count) {
    if (count <= 0) return;
    final chartW = math.max(1.0, totalWidth - _leftPad - _rightPad);
    final relX = (localX - _leftPad).clamp(0.0, chartW - 0.001);
    final idx = ((relX / chartW) * count).floor().clamp(0, count - 1);
    if (_selectedIndex != idx) {
      setState(() => _selectedIndex = idx);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final issuedColor = isDark
        ? AppColors.darkAdvanceCredit
        : AppColors.indigo600;
    final goodColor = isDark ? AppColors.darkGoodStock : AppColors.emerald600;
    final gridColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final labelColor = colorScheme.onSurfaceVariant;

    // Show at most the 14 most recent buckets so bars stay readable on 360dp
    final visible = widget.points.length > 14
        ? widget.points.sublist(widget.points.length - 14)
        : widget.points;

    final activeIdx = _selectedIndex != null && _selectedIndex! < visible.length
        ? _selectedIndex
        : null;
    final selectedPoint = activeIdx != null ? visible[activeIdx] : null;
    final duration = AppMotion.duration(context, AppMotion.emphasized);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.xs,
                children: [
                  _LegendDot(color: issuedColor, label: widget.issuedLabel),
                  _LegendDot(
                    color: goodColor,
                    label: widget.goodReturnedLabel,
                  ),
                ],
              ),
            ),
            if (selectedPoint != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHigh,
                  borderRadius: AppRadius.mdBorder,
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Text(
                  '${selectedPoint.label}: ${selectedPoint.issuedQty} / ${selectedPoint.goodReturnedQty}',
                  style: AppTypography.tabular(
                    (theme.textTheme.labelSmall ?? const TextStyle())
                        .copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ),
          ],
        ),
        const AppGap.sm(),
        // Screen readers get the numbers the bars show, one bucket per line.
        Semantics(
          container: true,
          label: [
            for (final p in visible)
              '${p.label}: ${widget.issuedLabel} ${p.issuedQty}, '
                  '${widget.goodReturnedLabel} ${p.goodReturnedQty}',
          ].join('\n'),
          child: ExcludeSemantics(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _selectAt(
                    d.localPosition.dx,
                    constraints.maxWidth,
                    visible.length,
                  ),
                  onHorizontalDragUpdate: (d) => _selectAt(
                    d.localPosition.dx,
                    constraints.maxWidth,
                    visible.length,
                  ),
                  onTap: () {},
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0.0, end: 1.0),
                    duration: duration,
                    curve: AppMotion.standardCurve,
                    builder: (context, progress, _) {
                      return SizedBox(
                        height: widget.height,
                        child: CustomPaint(
                          painter: _DualBarChartPainter(
                            points: visible,
                            issuedColor: issuedColor,
                            goodColor: goodColor,
                            gridColor: gridColor,
                            labelColor: labelColor,
                            highlightColor: colorScheme.primary.withValues(
                              alpha: isDark ? 0.14 : 0.08,
                            ),
                            selectedIndex: activeIdx,
                            progress: progress,
                          ),
                          child: const SizedBox.expand(),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

final class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const AppGap.hXs(),
        AppText(label, variant: AppTextVariant.label),
      ],
    );
  }
}

final class _DualBarChartPainter extends CustomPainter {
  _DualBarChartPainter({
    required this.points,
    required this.issuedColor,
    required this.goodColor,
    required this.gridColor,
    required this.labelColor,
    required this.highlightColor,
    required this.selectedIndex,
    required this.progress,
  });

  final List<ProductionTrendPoint> points;
  final Color issuedColor;
  final Color goodColor;
  final Color gridColor;
  final Color labelColor;
  final Color highlightColor;
  final int? selectedIndex;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || size.width <= 0 || size.height <= 0) return;

    const double bottomLabelHeight = 24;
    const double topPad = 10;
    const double leftPad = 36;
    const double rightPad = 8;

    final chartWidth = math.max(1.0, size.width - leftPad - rightPad);
    final chartHeight = math.max(1.0, size.height - bottomLabelHeight - topPad);

    var maxVal = 0;
    for (final p in points) {
      if (p.issuedQty > maxVal) maxVal = p.issuedQty;
      if (p.goodReturnedQty > maxVal) maxVal = p.goodReturnedQty;
    }
    if (maxVal <= 0) maxVal = 1;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.8;

    // Draw 3 horizontal gridlines (0%, 50%, 100%)
    for (final fraction in [0.0, 0.5, 1.0]) {
      final y = topPad + chartHeight * (1 - fraction);
      if (fraction == 0.0) {
        canvas.drawLine(
          Offset(leftPad, y),
          Offset(leftPad + chartWidth, y),
          gridPaint,
        );
      } else {
        // Dashed subtle gridlines above baseline
        const dashW = 4.0;
        const gapW = 4.0;
        var x = leftPad;
        while (x < leftPad + chartWidth) {
          final endX = math.min(x + dashW, leftPad + chartWidth);
          canvas.drawLine(Offset(x, y), Offset(endX, y), gridPaint);
          x += dashW + gapW;
        }
      }
      final tickVal = (maxVal * fraction).round();
      final tp = TextPainter(
        text: TextSpan(
          text: '$tickVal',
          style: TextStyle(color: labelColor, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: leftPad - 4);
      tp.paint(canvas, Offset(leftPad - tp.width - 4, y - tp.height / 2));
    }

    final slotWidth = chartWidth / points.length;
    final barPairWidth = math.min(slotWidth * 0.72, 26.0);
    final singleBarWidth = math.max(2.5, (barPairWidth - 2) / 2);
    final baseY = topPad + chartHeight;

    final issuedPaint = Paint()..color = issuedColor;
    final goodPaint = Paint()..color = goodColor;
    final selectedBgPaint = Paint()..color = highlightColor;

    // Label stride so x-axis never collides on 360dp
    final labelStep = points.length <= 7 ? 1 : (points.length <= 10 ? 2 : 3);

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final slotLeft = leftPad + slotWidth * i;
      final slotCenter = slotLeft + slotWidth / 2;

      if (selectedIndex == i) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(slotLeft + 2, topPad, slotWidth - 4, chartHeight),
            const Radius.circular(6),
          ),
          selectedBgPaint,
        );
      }

      final issuedH = (p.issuedQty / maxVal) * chartHeight * progress;
      final goodH = (p.goodReturnedQty / maxVal) * chartHeight * progress;

      final leftBarX = slotCenter - singleBarWidth - 1;
      final rightBarX = slotCenter + 1;

      if (issuedH > 0) {
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(leftBarX, baseY - issuedH, singleBarWidth, issuedH),
            topLeft: const Radius.circular(4),
            topRight: const Radius.circular(4),
          ),
          issuedPaint,
        );
      }
      if (goodH > 0) {
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(rightBarX, baseY - goodH, singleBarWidth, goodH),
            topLeft: const Radius.circular(4),
            topRight: const Radius.circular(4),
          ),
          goodPaint,
        );
      }

      if (i % labelStep == 0 || i == points.length - 1 || selectedIndex == i) {
        final tp = TextPainter(
          text: TextSpan(
            text: p.label,
            style: TextStyle(
              color: selectedIndex == i ? issuedColor : labelColor,
              fontSize: 9.5,
              fontWeight: selectedIndex == i ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: 44);
        final lx = (slotCenter - tp.width / 2).clamp(
          leftPad,
          size.width - tp.width,
        );
        tp.paint(canvas, Offset(lx, baseY + 5));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DualBarChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.issuedColor != issuedColor ||
        oldDelegate.goodColor != goodColor ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.progress != progress;
  }
}
