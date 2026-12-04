import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/design_system/app_motion.dart';
import 'package:business_manager/core/design_system/app_radius.dart';
import 'package:business_manager/core/design_system/app_spacing.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:motor/motor.dart';

/// Visual/behavioural flavour of [AppChip].
enum AppChipVariant {
  /// One-of-many selection (replaces `ChoiceChip`).
  choice,

  /// Toggle filter (replaces `FilterChip`).
  filter,

  /// Tap action (replaces `ActionChip`).
  action,

  /// Removable value, e.g. a selected item (replaces `InputChip`).
  input,
}

/// The single chip used across the app. Uses [GlassToggle.button] and
/// [GlassButton.custom] from `liquid_glass_widgets` when Liquid Glass is
/// active, and Material 3 chips for Modern Frosted Glass / Classic Solid.
final class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.variant = AppChipVariant.choice,
    this.selected = false,
    this.icon,
    this.avatar,
    this.onSelected,
    this.onPressed,
    this.onDeleted,
    this.tooltip,
    this.enabled = true,
    this.showCheckmark,
    this.dense = false,
  });

  /// Tap action chip.
  const AppChip.action({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.avatar,
    this.tooltip,
    this.enabled = true,
    this.dense = false,
  }) : variant = AppChipVariant.action,
       selected = false,
       onSelected = null,
       onDeleted = null,
       showCheckmark = null;

  /// Toggle filter chip.
  const AppChip.filter({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
    this.avatar,
    this.tooltip,
    this.enabled = true,
    this.showCheckmark,
    this.dense = false,
  }) : variant = AppChipVariant.filter,
       onPressed = null,
       onDeleted = null;

  /// Removable value chip.
  const AppChip.input({
    super.key,
    required this.label,
    this.onDeleted,
    this.onPressed,
    this.icon,
    this.avatar,
    this.tooltip,
    this.enabled = true,
    this.dense = false,
  }) : variant = AppChipVariant.input,
       selected = false,
       onSelected = null,
       showCheckmark = null;

  final String label;
  final AppChipVariant variant;
  final bool selected;
  final IconData? icon;

  /// Custom leading widget; takes precedence over [icon].
  final Widget? avatar;
  final ValueChanged<bool>? onSelected;
  final VoidCallback? onPressed;
  final VoidCallback? onDeleted;
  final String? tooltip;
  final bool enabled;

  /// Defaults to the Material behaviour (checkmark shown when selected).
  final bool? showCheckmark;

  /// Compact visual density for tight rows.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final d = context.density;
    final useDense = dense || d.isCompact;
    final quality = AppGlassQuality.resolve(context);
    final leading =
        avatar ?? (icon != null ? Icon(icon, size: d.iconSm) : null);
    final text = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);

    if (quality.enableLiquidContent) {
      final colorScheme = Theme.of(context).colorScheme;
      final themeText = Theme.of(context).textTheme.labelMedium;
      final showCheck = (showCheckmark ?? true) && selected;
      final content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading, SizedBox(width: d.xs)],
          if (leading == null &&
              showCheck &&
              (variant == AppChipVariant.choice ||
                  variant == AppChipVariant.filter)) ...[
            Icon(AppIcons.confirm, size: d.iconSm),
            SizedBox(width: d.xs),
          ],
          Flexible(
            child: DefaultTextStyle.merge(
              style: themeText,
              child: text,
            ),
          ),
          if (variant == AppChipVariant.input && onDeleted != null) ...[
            SizedBox(width: d.xs),
            GestureDetector(
              onTap: enabled ? onDeleted : null,
              child: Icon(AppIcons.close, size: d.iconSm),
            ),
          ],
        ],
      );

      final controlQuality = quality.glassQualityFor(
        role: AppLiquidGlassRole.control,
        isScrollable: Scrollable.maybeOf(context) != null,
      );
      Widget glassChip;
      if (variant == AppChipVariant.choice ||
          variant == AppChipVariant.filter) {
        glassChip = GlassToggle.button(
          value: selected,
          onChanged: enabled ? (onSelected ?? (_) {}) : null,
          activeColor: colorScheme.primary,
          quality: controlQuality,
          minHeight: useDense ? 30.0 : 34.0,
          padding: EdgeInsets.symmetric(
            horizontal: useDense ? d.sm : d.md,
            vertical: useDense ? 4 : 6,
          ),
          semanticLabel: label,
          semanticsInMutuallyExclusiveGroup: variant == AppChipVariant.choice,
          child: content,
        );
      } else {
        final effectiveTap = enabled ? (onPressed ?? onDeleted) : null;
        glassChip = GlassButton.custom(
          onTap: effectiveTap ?? () {},
          enabled: effectiveTap != null,
          shape: const LiquidRoundedSuperellipse(borderRadius: 100),
          quality: controlQuality,
          stretch: 0.25,
          label: label,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: useDense ? d.sm : d.md,
              vertical: useDense ? 5 : 7,
            ),
            child: content,
          ),
        );
      }

      if (tooltip != null && tooltip!.isNotEmpty) {
        glassChip = Tooltip(message: tooltip!, child: glassChip);
      }
      if (variant == AppChipVariant.choice ||
          variant == AppChipVariant.filter) {
        return SingleMotionBuilder(
          value: selected ? 1.03 : 1.0,
          from: selected ? 1.03 : 1.0,
          motion: AppMotion.spring(context, AppMotion.snappySpring),
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: glassChip,
        );
      }
      return glassChip;
    }

    const shape = RoundedRectangleBorder(borderRadius: AppRadius.fullBorder);
    final padding = EdgeInsets.symmetric(horizontal: d.xs);
    final density = useDense ? VisualDensity.compact : null;
    final tapTarget = d.isCompact ? MaterialTapTargetSize.shrinkWrap : null;

    final chip = switch (variant) {
      AppChipVariant.choice => ChoiceChip(
        label: text,
        avatar: leading,
        selected: selected,
        onSelected: enabled ? onSelected : null,
        tooltip: tooltip,
        shape: shape,
        labelPadding: padding,
        visualDensity: density,
        materialTapTargetSize: tapTarget,
        showCheckmark: showCheckmark,
      ),
      AppChipVariant.filter => FilterChip(
        label: text,
        avatar: leading,
        selected: selected,
        onSelected: enabled ? onSelected : null,
        tooltip: tooltip,
        shape: shape,
        labelPadding: padding,
        visualDensity: density,
        materialTapTargetSize: tapTarget,
        showCheckmark: showCheckmark,
      ),
      AppChipVariant.action => ActionChip(
        label: text,
        avatar: leading,
        onPressed: enabled ? onPressed : null,
        tooltip: tooltip,
        shape: shape,
        labelPadding: padding,
        visualDensity: density,
        materialTapTargetSize: tapTarget,
      ),
      AppChipVariant.input => InputChip(
        label: text,
        avatar: leading,
        onPressed: enabled ? onPressed : null,
        onDeleted: enabled ? onDeleted : null,
        tooltip: tooltip,
        shape: shape,
        labelPadding: padding,
        visualDensity: density,
        materialTapTargetSize: tapTarget,
        isEnabled: enabled,
      ),
    };

    if (variant == AppChipVariant.choice || variant == AppChipVariant.filter) {
      return SingleMotionBuilder(
        value: selected ? 1.03 : 1.0,
        from: selected ? 1.03 : 1.0,
        motion: AppMotion.spring(context, AppMotion.snappySpring),
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: chip,
      );
    }
    return chip;
  }
}

/// A wrapping (or horizontally scrolling) group of selectable chips.
///
/// Single selection: pass [value] + [onChanged].
/// Multi selection: use [AppChipGroup.multi] with [values] + [onChangedMulti].
final class AppChipGroup<T> extends StatelessWidget {
  const AppChipGroup({
    super.key,
    required this.items,
    required this.itemLabelBuilder,
    required this.value,
    required this.onChanged,
    this.itemIconBuilder,
    this.scrollable = false,
    this.spacing = AppSpacing.xs,
    this.enabled = true,
  }) : values = const [],
       onChangedMulti = null,
       multi = false;

  const AppChipGroup.multi({
    super.key,
    required this.items,
    required this.itemLabelBuilder,
    required this.values,
    required this.onChangedMulti,
    this.itemIconBuilder,
    this.scrollable = false,
    this.spacing = AppSpacing.xs,
    this.enabled = true,
  }) : value = null,
       onChanged = null,
       multi = true;

  final List<T> items;
  final String Function(T item) itemLabelBuilder;
  final IconData? Function(T item)? itemIconBuilder;
  final T? value;
  final ValueChanged<T>? onChanged;
  final List<T> values;
  final ValueChanged<List<T>>? onChangedMulti;
  final bool multi;

  /// Single horizontal scrolling row instead of wrapping lines.
  final bool scrollable;
  final double spacing;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final d = context.density;
    final effectiveSpacing = d.isCompact ? d.xs : spacing;
    final chips = [
      for (final item in items)
        multi
            ? AppChip.filter(
                label: itemLabelBuilder(item),
                icon: itemIconBuilder?.call(item),
                selected: values.contains(item),
                enabled: enabled && onChangedMulti != null,
                onSelected: (sel) {
                  final next = [...values];
                  sel ? next.add(item) : next.remove(item);
                  onChangedMulti?.call(next);
                },
              )
            : AppChip(
                label: itemLabelBuilder(item),
                icon: itemIconBuilder?.call(item),
                selected: value == item,
                enabled: enabled && onChanged != null,
                onSelected: (_) => onChanged?.call(item),
              ),
    ];

    if (scrollable) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < chips.length; i++) ...[
              if (i > 0) SizedBox(width: effectiveSpacing),
              chips[i],
            ],
          ],
        ),
      );
    }
    return Wrap(
      spacing: effectiveSpacing,
      runSpacing: effectiveSpacing,
      children: chips,
    );
  }
}
