import 'package:business_manager/core/design_system/app_breakpoints.dart';
import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/widgets/app_empty_state.dart';
import 'package:business_manager/core/widgets/app_icon_button.dart';
import 'package:business_manager/core/widgets/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Responsive split-pane container:
/// - `< 1024dp` (`compact` / `medium`): renders [master] full-width (normal
///   push navigation).
/// - `>= 1024dp` (`expanded`): renders a side-by-side `40% / 60%` workspace
///   with [master] on the left and [detail] (plus optional full-screen button)
///   on the right.
final class AppMasterDetailSplit extends StatelessWidget {
  const AppMasterDetailSplit({
    super.key,
    required this.master,
    this.detail,
    this.detailTitle,
    this.onOpenFullScreen,
    this.emptyTitle,
    this.emptyIcon = AppIcons.info,
    this.masterFlex = 4,
    this.detailFlex = 6,
  });

  final Widget master;
  final Widget? detail;
  final String? detailTitle;
  final VoidCallback? onOpenFullScreen;
  final String? emptyTitle;
  final IconData emptyIcon;
  final int masterFlex;
  final int detailFlex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final sizeClass = AppBreakpoints.fromWidth(constraints.maxWidth);
        if (!sizeClass.isExpanded) {
          return master;
        }

        final d = context.density;
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final isDark = theme.brightness == Brightness.dark;
        final l10n = context.l10n;
        final borderColor = isDark
            ? AppColors.darkBorder
            : AppColors.lightBorder;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: masterFlex,
              child: ClipRect(child: master),
            ),
            VerticalDivider(width: 1, thickness: 1, color: borderColor),
            Expanded(
              flex: detailFlex,
              child: ClipRect(
                child: ColoredBox(
                  color: colorScheme.surface.withValues(alpha: 0.45),
                  child: detail == null
                      ? AppEmptyState(
                          icon: emptyIcon,
                          title: emptyTitle ?? l10n.uxSelectItemToView,
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (detailTitle != null ||
                                onOpenFullScreen != null)
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: d.lg,
                                  vertical: d.xs,
                                ),
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(color: borderColor),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: detailTitle != null
                                          ? AppText(
                                              detailTitle!,
                                              variant: AppTextVariant.bodyLarge,
                                              fontWeight: FontWeight.w700,
                                              maxLines: 1,
                                            )
                                          : const SizedBox.shrink(),
                                    ),
                                    if (onOpenFullScreen != null)
                                      AppIconButton(
                                        icon: AppIcons.openInFull,
                                        tooltip: l10n.uxOpenFullScreen,
                                        onPressed: onOpenFullScreen,
                                      ),
                                  ],
                                ),
                              ),
                            Expanded(child: detail!),
                          ],
                        ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
