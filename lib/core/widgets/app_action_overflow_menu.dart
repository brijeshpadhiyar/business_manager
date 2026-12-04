import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:material_ui/material_ui.dart';

/// Single menu entry inside [AppActionOverflowMenu].
@immutable
final class AppOverflowMenuItem {
  const AppOverflowMenuItem({
    required this.id,
    required this.label,
    this.icon,
    this.isDestructive = false,
  });

  final String id;
  final String label;
  final IconData? icon;
  final bool isDestructive;
}

/// Standardized 48dp overflow menu for secondary/utility detail actions so
/// primary CTAs stay clear and uncrowded.
final class AppActionOverflowMenu extends StatelessWidget {
  const AppActionOverflowMenu({
    super.key,
    required this.items,
    required this.onSelected,
    this.tooltip,
    this.icon = AppIcons.more,
  });

  final List<AppOverflowMenuItem> items;
  final ValueChanged<String> onSelected;
  final String? tooltip;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final d = context.density;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tip = tooltip ?? context.l10n.uxMoreActions;
    final tokens = context.surfaceTokens;
    final isDark = theme.brightness == Brightness.dark;
    final isLiquid = tokens.surfaceStyle == AppSurfaceStyle.liquidAurora;

    return PopupMenuButton<String>(
      tooltip: tip,
      icon: Icon(icon, size: d.iconMd),
      color: tokens.glassFillStrong,
      surfaceTintColor: Colors.transparent,
      elevation: isDark || isLiquid ? 2 : 6,
      shadowColor: tokens.cardShadow,
      shape: RoundedRectangleBorder(
        borderRadius: d.radiusLgBorder,
        side: BorderSide(color: tokens.glassBorder),
      ),
      constraints: BoxConstraints(
        minWidth: d.touchTargetMin,
        minHeight: d.touchTargetMin,
      ),
      onSelected: onSelected,
      itemBuilder: (ctx) => [
        for (final item in items)
          PopupMenuItem<String>(
            value: item.id,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (item.icon != null) ...[
                  Icon(
                    item.icon,
                    size: d.iconMd,
                    color: item.isDestructive
                        ? colorScheme.error
                        : colorScheme.onSurfaceVariant,
                  ),
                  SizedBox(width: d.sm),
                ],
                Text(
                  item.label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: item.isDestructive
                        ? colorScheme.error
                        : colorScheme.onSurface,
                    fontWeight: item.isDestructive ? FontWeight.w600 : null,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
