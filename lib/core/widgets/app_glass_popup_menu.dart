import 'dart:math' as math;

import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/design_system/app_motion.dart';
import 'package:business_manager/core/design_system/app_shadows.dart';
import 'package:business_manager/core/widgets/app_liquid_glass.dart';
import 'package:material_ui/material_ui.dart';

/// Single entry rendered inside [showAppGlassPopupMenu].
@immutable
final class AppGlassMenuItem<T> {
  const AppGlassMenuItem({
    required this.value,
    required this.label,
    this.icon,
    this.selected = false,
    this.enabled = true,
    this.isDestructive = false,
    this.maxLines = 2,
  });

  final T value;
  final String label;
  final IconData? icon;
  final bool selected;
  final bool enabled;
  final bool isDestructive;
  final int maxLines;
}

/// Shows an accessible frosted-glass popup menu anchored to [context].
///
/// Uses [AppChromeGlass] (`AppLiquidGlassRole.overlay`) so menus blur and frost
/// underlying text cleanly in both `Modern Frosted Glass` and `Liquid Glass`,
/// preventing background form fields or list items from bleeding through.
///
/// Returns a record `(value: T)` when an item is selected, or `null` when
/// dismissed (allowing nullable `T?` values to be distinguished cleanly).
Future<({T value})?> showAppGlassPopupMenu<T>({
  required BuildContext context,
  required List<AppGlassMenuItem<T>> items,
  bool matchAnchorWidth = false,
  bool alignEnd = false,
  double minWidth = 168,
  double maxWidth = 340,
}) {
  final anchorBox = context.findRenderObject() as RenderBox?;
  final overlayState = Overlay.of(context);
  final overlayBox = overlayState.context.findRenderObject() as RenderBox?;

  final Rect anchorRect;
  if (anchorBox != null &&
      overlayBox != null &&
      anchorBox.hasSize &&
      overlayBox.hasSize) {
    final topLeft = anchorBox.localToGlobal(Offset.zero, ancestor: overlayBox);
    anchorRect = topLeft & anchorBox.size;
  } else {
    final screen = MediaQuery.sizeOf(context);
    anchorRect = Rect.fromCenter(
      center: screen.center(Offset.zero),
      width: 220,
      height: 48,
    );
  }

  final navigator = Navigator.of(context);
  final capturedThemes = InheritedTheme.capture(
    from: context,
    to: navigator.context,
  );

  return navigator.push<({T value})>(
    _AppGlassPopupRoute<T>(
      items: items,
      anchorRect: anchorRect,
      matchAnchorWidth: matchAnchorWidth,
      alignEnd: alignEnd,
      minWidth: minWidth,
      maxWidth: maxWidth,
      capturedThemes: capturedThemes,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: AppMotion.duration(
        context,
        const Duration(milliseconds: 160),
      ),
    ),
  );
}

final class _AppGlassPopupRoute<T> extends PopupRoute<({T value})> {
  _AppGlassPopupRoute({
    required this.items,
    required this.anchorRect,
    required this.matchAnchorWidth,
    required this.alignEnd,
    required this.minWidth,
    required this.maxWidth,
    required this.capturedThemes,
    required this.barrierLabel,
    required this.transitionDuration,
  });

  final List<AppGlassMenuItem<T>> items;
  final Rect anchorRect;
  final bool matchAnchorWidth;
  final bool alignEnd;
  final double minWidth;
  final double maxWidth;
  final CapturedThemes capturedThemes;

  @override
  final String barrierLabel;

  @override
  bool get barrierDismissible => true;

  @override
  Color? get barrierColor => Colors.transparent;

  @override
  final Duration transitionDuration;

  @override
  Duration get reverseTransitionDuration => Duration(
    milliseconds: (transitionDuration.inMilliseconds * 0.75).round(),
  );

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final media = MediaQuery.of(context);
    final safePadding = media.padding;
    final viewSize = media.size;
    final spaceBelow =
        (viewSize.height - safePadding.bottom - 8.0) -
        (anchorRect.bottom + 4.0);
    final spaceAbove = (anchorRect.top - 4.0) - (safePadding.top + 8.0);
    final openAbove = spaceBelow < 160.0 && spaceAbove > spaceBelow;
    final maxMenuHeight = math.max(
      120.0,
      math.min(360.0, openAbove ? spaceAbove : spaceBelow),
    );
    final availableWidth = math.max(120.0, viewSize.width - 24.0);
    final resolvedMinWidth = matchAnchorWidth
        ? anchorRect.width.clamp(120.0, availableWidth)
        : minWidth.clamp(120.0, availableWidth);
    final resolvedMaxWidth = matchAnchorWidth
        ? anchorRect.width.clamp(120.0, availableWidth)
        : maxWidth.clamp(resolvedMinWidth, availableWidth);

    final Widget menu = capturedThemes.wrap(
      _AppGlassMenuPanel<T>(
        items: items,
        minWidth: resolvedMinWidth,
        maxWidth: resolvedMaxWidth,
        maxHeight: maxMenuHeight,
        onSelected: (value) => Navigator.of(context).pop((value: value)),
      ),
    );

    final CurvedAnimation curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return SafeArea(
      child: CustomSingleChildLayout(
        delegate: _GlassMenuLayoutDelegate(
          anchorRect: anchorRect,
          safePadding: safePadding,
          openAbove: openAbove,
          alignEnd: alignEnd,
        ),
        child: FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.95, end: 1.0).animate(curved),
            alignment: openAbove
                ? (alignEnd ? Alignment.bottomRight : Alignment.bottomLeft)
                : (alignEnd ? Alignment.topRight : Alignment.topLeft),
            child: menu,
          ),
        ),
      ),
    );
  }
}

final class _GlassMenuLayoutDelegate extends SingleChildLayoutDelegate {
  const _GlassMenuLayoutDelegate({
    required this.anchorRect,
    required this.safePadding,
    required this.openAbove,
    required this.alignEnd,
  });

  final Rect anchorRect;
  final EdgeInsets safePadding;
  final bool openAbove;
  final bool alignEnd;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    const minX = 12.0;
    final maxX = math.max(minX, size.width - childSize.width - 12.0);
    final rawX = alignEnd
        ? anchorRect.right - childSize.width
        : anchorRect.left;
    final x = rawX.clamp(minX, maxX);

    const minY = 8.0;
    final maxY = math.max(minY, size.height - childSize.height - 8.0);
    final rawY = openAbove
        ? (anchorRect.top - safePadding.top - 4.0 - childSize.height)
        : (anchorRect.bottom - safePadding.top + 4.0);
    final y = rawY.clamp(minY, maxY);

    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_GlassMenuLayoutDelegate oldDelegate) =>
      anchorRect != oldDelegate.anchorRect ||
      safePadding != oldDelegate.safePadding ||
      openAbove != oldDelegate.openAbove ||
      alignEnd != oldDelegate.alignEnd;
}

final class _AppGlassMenuPanel<T> extends StatelessWidget {
  const _AppGlassMenuPanel({
    required this.items,
    required this.minWidth,
    required this.maxWidth,
    required this.maxHeight,
    required this.onSelected,
  });

  final List<AppGlassMenuItem<T>> items;
  final double minWidth;
  final double maxWidth;
  final double maxHeight;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.surfaceTokens;
    final d = context.density;
    final isDark = theme.brightness == Brightness.dark;

    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: minWidth,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
      ),
      child: RepaintBoundary(
        child: AppChromeGlass(
          role: AppLiquidGlassRole.overlay,
          fill: tokens.glassFillStrong,
          borderRadius: d.radiusLgBorder,
          border: Border.all(color: tokens.glassBorder, width: 1.2),
          shadows: AppShadows.of(context).surfaceOverlay(tokens.surfaceStyle),
          child: Material(
            type: MaterialType.transparency,
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(vertical: d.xs),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final item in items)
                    _MenuItemTile<T>(
                      item: item,
                      isDark: isDark,
                      scheme: scheme,
                      textTheme: theme.textTheme,
                      density: d,
                      onTap: item.enabled ? () => onSelected(item.value) : null,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _MenuItemTile<T> extends StatelessWidget {
  const _MenuItemTile({
    required this.item,
    required this.isDark,
    required this.scheme,
    required this.textTheme,
    required this.density,
    required this.onTap,
  });

  final AppGlassMenuItem<T> item;
  final bool isDark;
  final ColorScheme scheme;
  final TextTheme textTheme;
  final AppDensityTokens density;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color fg = !item.enabled
        ? scheme.onSurface.withValues(alpha: 0.38)
        : item.isDestructive
        ? scheme.error
        : item.selected
        ? scheme.primary
        : scheme.onSurface;

    final Color? highlightFill = item.selected
        ? scheme.primaryContainer.withValues(alpha: isDark ? 0.42 : 0.56)
        : null;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: density.xs, vertical: 1),
      child: Semantics(
        button: true,
        selected: item.selected,
        enabled: item.enabled,
        label: item.label,
        child: Material(
          color: highlightFill ?? Colors.transparent,
          borderRadius: density.radiusMdBorder,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: density.radiusMdBorder,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: density.touchTargetMin),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: density.md,
                  vertical: density.sm,
                ),
                child: Row(
                  children: [
                    if (item.icon != null) ...[
                      Icon(
                        item.icon,
                        size: density.iconMd,
                        color: item.isDestructive
                            ? scheme.error
                            : (item.selected
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant),
                      ),
                      SizedBox(width: density.sm),
                    ],
                    Expanded(
                      child: Text(
                        item.label,
                        softWrap: true,
                        maxLines: item.maxLines,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: fg,
                          fontWeight: (item.selected || item.isDestructive)
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    if (item.selected) ...[
                      SizedBox(width: density.sm),
                      Icon(
                        AppIcons.confirm,
                        size: density.iconSm + 2,
                        color: scheme.primary,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
