import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:business_manager/core/design_system/app_motion.dart';
import 'package:g1455/g1455.dart';
import 'package:material_ui/material_ui.dart';
import 'package:motor/motor.dart';

/// Compact accessible switch tile with subtle spring micro-motion.
///
/// Uses [GlassSwitch] from `g1455` when Liquid Glass is active, and Material 3
/// [SwitchListTile] for Modern Frosted Glass / Classic Solid.
final class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.enabled = true,
  });

  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final d = context.density;
    final quality = AppGlassQuality.resolve(context);
    final effectiveOnChanged = enabled ? onChanged : null;

    if (quality.enableLiquidContent) {
      final colorScheme = Theme.of(context).colorScheme;
      final row = InkWell(
        borderRadius: d.radiusMdBorder,
        onTap: effectiveOnChanged != null
            ? () => effectiveOnChanged(!value)
            : null,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: d.isCompact ? d.xxs : d.xs),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: textTheme.bodyMedium?.copyWith(
                        color: enabled ? null : colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (subtitle != null) ...[
                      SizedBox(height: d.xxs),
                      Text(
                        subtitle!,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: d.sm),
              GlassSwitch(
                value: value,
                onChanged: effectiveOnChanged,
                activeColor: colorScheme.primary,
                trackColor: colorScheme.surfaceContainerHighest.withValues(
                  alpha: Theme.of(context).brightness == Brightness.dark
                      ? 0.55
                      : 0.70,
                ),
                dropScale: 1.0,
                dropWiden: 0,
                dropMotion: GlassDropMotion.none,
                semanticLabel: label,
              ),
            ],
          ),
        ),
      );

      return MergeSemantics(
        child: SingleMotionBuilder(
          value: value ? 1.0 : 0.992,
          from: value ? 1.0 : 0.992,
          motion: AppMotion.spring(context, AppMotion.snappySpring),
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: row,
        ),
      );
    }

    return SingleMotionBuilder(
      value: value ? 1.0 : 0.992,
      from: value ? 1.0 : 0.992,
      motion: AppMotion.spring(context, AppMotion.snappySpring),
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: SwitchListTile(
        value: value,
        onChanged: effectiveOnChanged,
        title: Text(label, style: textTheme.bodyMedium),
        subtitle: subtitle != null
            ? Text(subtitle!, style: textTheme.bodySmall)
            : null,
        dense: true,
        visualDensity: d.isCompact
            ? VisualDensity.compact
            : VisualDensity.standard,
        contentPadding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: d.radiusMdBorder),
      ),
    );
  }
}
