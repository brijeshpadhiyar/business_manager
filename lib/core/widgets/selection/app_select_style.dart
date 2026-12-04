import 'package:business_manager/core/design_system/app_breakpoints.dart';
import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/design_system/app_shadows.dart';
import 'package:business_manager/core/design_system/app_sizing.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/widgets/app_liquid_glass.dart';
import 'package:business_manager/core/widgets/app_loader.dart';
import 'package:business_manager/core/widgets/app_text.dart';
import 'package:business_manager/core/widgets/selection/app_select_types.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:material_ui/material_ui.dart';

/// Internal bridge between the app design system and `dropdown_search`.
///
/// This is the ONLY place (together with `app_select.dart` and
/// `app_multi_select.dart`) allowed to import `dropdown_search`. Feature code
/// must use [AppSelect] / [AppMultiSelect].
abstract final class AppSelectStyle {
  /// Default async page size.
  static const int defaultPageSize = 30;

  /// Debounce applied to search typing before the loader / filter runs.
  static const Duration searchDelay = Duration(milliseconds: 300);

  /// Resolves [AppSelectPresentation.auto] against the current window width.
  static AppSelectPresentation resolve(
    BuildContext context,
    AppSelectPresentation presentation,
  ) {
    if (presentation != AppSelectPresentation.auto) return presentation;
    final width = MediaQuery.sizeOf(context).width;
    return AppBreakpoints.fromWidth(width).isCompact
        ? AppSelectPresentation.bottomSheet
        : AppSelectPresentation.menu;
  }

  static double sheetMaxHeight(BuildContext context) =>
      MediaQuery.sizeOf(context).height * 0.8;

  static InputDecoration fieldDecoration({
    required BuildContext context,
    required String label,
    String? hint,
    String? errorText,
    required bool enabled,
  }) {
    final liquid = AppLiquidGlass.controlUsesGlass(context);
    return InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: errorText,
      enabled: enabled,
      fillColor: liquid ? Colors.transparent : null,
    );
  }

  static Widget wrapField(BuildContext context, Widget child) {
    if (!AppLiquidGlass.controlUsesGlass(context)) return child;
    return AppLiquidGlass(
      role: AppLiquidGlassRole.control,
      borderRadius: context.density.radiusMdBorder.topLeft.x,
      fill: context.surfaceTokens.inputGlassFill,
      isScrollable: Scrollable.maybeOf(context) != null,
      child: child,
    );
  }

  static Widget Function(BuildContext, Widget) popupContainerBuilder(
    AppSelectPresentation resolved,
  ) {
    return (context, popupWidget) {
      if (!AppGlassQuality.resolve(context).enableLiquidShader) {
        return popupWidget;
      }
      final tokens = context.surfaceTokens;
      final d = context.density;
      final radius = switch (resolved) {
        AppSelectPresentation.bottomSheet => BorderRadius.vertical(
          top: Radius.circular(d.radiusXl),
        ),
        AppSelectPresentation.dialog => d.radiusXlBorder,
        _ => d.radiusLgBorder,
      };
      return AppChromeGlass(
        role: AppLiquidGlassRole.overlay,
        fill: tokens.dialogGlassFill,
        borderRadius: radius,
        shadows: AppShadows.of(context).surfaceOverlay(tokens.surfaceStyle),
        child: popupWidget,
      );
    };
  }

  static TextFieldProps searchField(BuildContext context) {
    final d = context.density;
    return TextFieldProps(
      autofocus: true,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: context.l10n.selectSearchHint,
        prefixIcon: Icon(AppIcons.search, size: d.iconMd),
        isDense: true,
      ),
    );
  }

  // Popups use the same glass tokens as AppDialog / AppBottomSheet so they
  // match the selected surface style (frosted in glass modes, solid in
  // Classic). They sit over content without a blur, so they use the
  // strongest fill to stay readable.
  static MenuProps menu(BuildContext context) {
    final tokens = context.surfaceTokens;
    final d = context.density;
    final liquid = AppGlassQuality.resolve(context).enableLiquidShader;
    return MenuProps(
      backgroundColor: liquid ? Colors.transparent : tokens.glassFillStrong,
      elevation: liquid ? 0 : 3,
      shape: RoundedRectangleBorder(
        borderRadius: d.radiusLgBorder,
        side: liquid ? BorderSide.none : BorderSide(color: tokens.glassBorder),
      ),
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.only(top: d.xs),
    );
  }

  static ModalBottomSheetProps sheet(BuildContext context) {
    final tokens = context.surfaceTokens;
    final d = context.density;
    final liquid = AppGlassQuality.resolve(context).enableLiquidShader;
    return ModalBottomSheetProps(
      backgroundColor: liquid ? Colors.transparent : tokens.dialogGlassFill,
      showDragHandle: !liquid,
      useSafeArea: true,
      isScrollControlled: true,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(d.radiusXl)),
      ),
    );
  }

  static DialogProps dialog(BuildContext context) {
    final tokens = context.surfaceTokens;
    final d = context.density;
    final liquid = AppGlassQuality.resolve(context).enableLiquidShader;
    return DialogProps(
      backgroundColor: liquid ? Colors.transparent : tokens.dialogGlassFill,
      barrierDismissible: true,
      shape: RoundedRectangleBorder(
        borderRadius: d.radiusXlBorder,
        side: liquid ? BorderSide.none : BorderSide(color: tokens.glassBorder),
      ),
      clipBehavior: Clip.antiAlias,
    );
  }

  static BoxConstraints constraintsFor(
    BuildContext context,
    AppSelectPresentation resolved,
  ) {
    return switch (resolved) {
      AppSelectPresentation.menu => const BoxConstraints(maxHeight: 360),
      AppSelectPresentation.dialog => const BoxConstraints(
        maxHeight: 520,
        maxWidth: AppSizing.maxDialogWidth,
      ),
      _ => BoxConstraints(maxHeight: sheetMaxHeight(context)),
    };
  }

  static Widget? title(String label, AppSelectPresentation resolved) {
    if (resolved == AppSelectPresentation.menu) return null;
    return Builder(
      builder: (context) {
        final d = context.density;
        return Padding(
          padding: EdgeInsets.fromLTRB(d.lg, 0, d.lg, d.xs),
          child: AppText(label, variant: AppTextVariant.label),
        );
      },
    );
  }

  static Widget empty(BuildContext context, String _) =>
      _Message(icon: AppIcons.search, text: context.l10n.selectNoResults);

  static Widget error(BuildContext context, String _, Object? _) =>
      _Message(icon: AppIcons.error, text: context.l10n.selectLoadError);

  static Widget loading(BuildContext context, String _) => Padding(
    padding: EdgeInsets.all(context.density.xl),
    child: const Center(child: AppSpinner(size: 28)),
  );

  static InfiniteScrollProps infiniteScroll(int pageSize) =>
      InfiniteScrollProps(
        loadProps: LoadProps(take: pageSize),
        loadingMoreBuilder: (context, _) => Padding(
          padding: EdgeInsets.all(context.density.md),
          child: const Center(child: AppSpinner(size: 20)),
        ),
      );

  /// Popup row: title, optional subtitle/leading, check mark when selected.
  static Widget item<T>({
    required BuildContext context,
    required T item,
    required bool isDisabled,
    required bool isSelected,
    required String Function(T) labelOf,
    String? Function(T)? subtitleOf,
    Widget? Function(T)? leadingOf,
    bool showCheck = true,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final d = context.density;
    final subtitle = subtitleOf?.call(item);
    final leading = leadingOf?.call(item);
    final color = isDisabled
        ? scheme.onSurface.withValues(alpha: 0.38)
        : (isSelected ? scheme.primary : scheme.onSurface);

    return Semantics(
      selected: isSelected,
      enabled: !isDisabled,
      child: Container(
        constraints: BoxConstraints(minHeight: d.touchTargetMin),
        padding: EdgeInsets.symmetric(
          horizontal: d.lg,
          vertical: d.sm,
        ),
        color: isSelected
            ? scheme.primaryContainer.withValues(alpha: 0.35)
            : null,
        child: Row(
          children: [
            if (leading != null) ...[
              leading,
              SizedBox(width: d.md),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    labelOf(item),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: color,
                      fontWeight: isSelected ? FontWeight.w600 : null,
                    ),
                  ),
                  if (subtitle != null && subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            if (showCheck && isSelected)
              Icon(AppIcons.confirm, size: d.iconMd, color: color),
          ],
        ),
      ),
    );
  }

  /// Case-insensitive "contains" filter on the label (and subtitle).
  static bool matches<T>(
    T item,
    String filter,
    String Function(T) labelOf,
    String? Function(T)? subtitleOf,
  ) {
    final q = filter.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (labelOf(item).toLowerCase().contains(q)) return true;
    final sub = subtitleOf?.call(item);
    return sub != null && sub.toLowerCase().contains(q);
  }
}

final class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    final d = context.density;
    return Padding(
      padding: EdgeInsets.all(d.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: d.iconLg),
          SizedBox(height: d.sm),
          AppText(text, textAlign: TextAlign.center, color: color),
        ],
      ),
    );
  }
}
