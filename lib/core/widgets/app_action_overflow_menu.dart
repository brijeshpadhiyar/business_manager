import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/widgets/app_glass_popup_menu.dart';
import 'package:business_manager/core/widgets/app_icon_button.dart';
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
/// primary CTAs stay clear and uncrowded. Opens a frosted glass overlay menu.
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
    final tip = tooltip ?? context.l10n.uxMoreActions;

    return Builder(
      builder: (triggerContext) => AppIconButton(
        icon: icon,
        tooltip: tip,
        onPressed: () async {
          final picked = await showAppGlassPopupMenu<String>(
            context: triggerContext,
            alignEnd: true,
            items: [
              for (final item in items)
                AppGlassMenuItem<String>(
                  value: item.id,
                  label: item.label,
                  icon: item.icon,
                  isDestructive: item.isDestructive,
                ),
            ],
          );
          if (picked != null) {
            onSelected(picked.value);
          }
        },
      ),
    );
  }
}
