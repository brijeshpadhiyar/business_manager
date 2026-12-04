import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/widgets/app_glass_surface.dart';
import 'package:material_ui/material_ui.dart';

/// Refined Material 3 StitchFlow V1.3 card defaulting to 120Hz lightweight
/// frosted glassmorphism (`glassStyle: AppGlassStyle.lightweight`) with
/// translucent specular highlight, luminous glass border, and soft depth.
///
/// Pass `glassStyle: AppGlassStyle.full, blurSigma: 12` explicitly for showcase
/// Hero banners or standalone focal panels that benefit from live backdrop blur.
final class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.color,
    this.borderColor,
    this.gradient,
    this.borderRadius,
    this.isGlass = true,
    this.glassStyle = AppGlassStyle.lightweight,
    this.blurSigma = 0,
    this.elevated = true,
    this.enablePressScale = false,
    this.backdropKey,
    this.semanticLabel,
  }) : _isListItem = false;

  /// High-refresh-rate lightweight frosted glass card optimized for dense
  /// scrolling lists and nested card grids (zero per-row `BackdropFilter`
  /// readback and zero scroll-start press-scale rebuilds).
  const AppCard.listItem({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.color,
    this.borderColor,
    this.gradient,
    this.borderRadius,
    this.elevated = true,
    this.semanticLabel,
  }) : isGlass = true,
       glassStyle = AppGlassStyle.lightweight,
       blurSigma = 0,
       enablePressScale = false,
       backdropKey = null,
       _isListItem = true;

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final Gradient? gradient;
  final BorderRadius? borderRadius;
  final bool isGlass;
  final AppGlassStyle glassStyle;
  final double blurSigma;
  final bool elevated;
  final bool enablePressScale;
  final BackdropKey? backdropKey;
  final String? semanticLabel;

  /// List rows get their own repaint layer (scrolling moves cached pixels
  /// instead of repainting each row) and use Liquid Glass when enabled.
  final bool _isListItem;

  @override
  Widget build(BuildContext context) {
    final d = context.density;
    final resolvedPadding = padding ?? d.cardPadding;
    final resolvedRadius = borderRadius ?? d.radiusLgBorder;

    final glass = AppGlassSurface(
      padding: resolvedPadding,
      borderRadius: resolvedRadius,
      blurSigma: blurSigma,
      glassStyle: glassStyle,
      tintColor: color,
      borderColor: borderColor,
      gradient: gradient,
      elevated: elevated,
      onTap: onTap,
      enablePressScale: enablePressScale,
      backdropKey: backdropKey,
      isolateRepaintBoundary: _isListItem,
      allowLiquidShape: true,
      isListItem: _isListItem,
      child: child,
    );
    if (semanticLabel != null || onTap != null) {
      return Semantics(
        container: true,
        label: semanticLabel,
        button: onTap != null,
        child: glass,
      );
    }
    return glass;
  }
}
