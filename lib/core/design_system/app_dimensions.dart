import 'package:business_manager/core/design_system/app_sizing.dart';

/// Semantic dimension tokens exposing standardized sizing constants across
/// mobile, tablet, web, and desktop layouts (`AppSizing` alias + layout bounds).
abstract final class AppDimensions {
  static const double inputHeight = AppSizing.inputHeight;
  static const double buttonHeight = AppSizing.buttonHeight;
  static const double appBarHeight = AppSizing.appBarHeight;
  static const double navBarHeight = AppSizing.navBarHeight;
  static const double touchTargetMin = AppSizing.touchTargetMin;

  static const double iconSm = AppSizing.iconSm;
  static const double iconMd = AppSizing.iconMd;
  static const double iconLg = AppSizing.iconLg;
  static const double iconXl = AppSizing.iconXl;
  static const double iconHero = AppSizing.iconHero;

  static const double narrowContentWidth = AppSizing.narrowContentWidth;
  static const double standardContentWidth = AppSizing.standardContentWidth;
  static const double wideContentWidth = AppSizing.wideContentWidth;
  static const double maxDialogWidth = AppSizing.maxDialogWidth;
  static const double desktopSidebarWidth = AppSizing.desktopSidebarWidth;
  static const double navigationRailWidth = 76;
}
