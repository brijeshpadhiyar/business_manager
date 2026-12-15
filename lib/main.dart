import 'package:business_manager/bootstrap.dart';
import 'package:business_manager/core/config/app_config.dart';

/// Single default application entrypoint.
/// Reads environment defines from `--dart-define-from-file=config/prod.local.json`
/// and defaults to the `prod` configuration when `APP_FLAVOR` is omitted.
Future<void> main() async {
  await bootstrap(AppConfig.fromEnvironment());
}
