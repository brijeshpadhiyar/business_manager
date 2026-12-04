import 'dart:async';

import 'package:business_manager/features/business_profile/presentation/business_setup_status.dart';
import 'package:business_manager/app.dart';
import 'package:business_manager/core/config/app_config.dart';
import 'package:business_manager/core/config/app_logger.dart';
import 'package:business_manager/core/database/database_initializer.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/platform/platform_env.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:business_manager/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:business_manager/features/notifications/data/services/notification_refresh_coordinator.dart';
import 'package:business_manager/features/notifications/domain/services/local_notification_service.dart';
import 'package:business_manager/features/security/presentation/bloc/app_lock_cubit.dart';
import 'package:business_manager/features/sync/presentation/bloc/sync_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Shared application startup sequence across all flavors and platforms.
Future<void> bootstrap(AppConfig config) async {
  WidgetsFlutterBinding.ensureInitialized();

  // Keep decoded image memory bounded on mobile while preserving smooth scroll
  // thumbnail caching (default Flutter ceiling is 100 MB / 1000 images).
  final imageCache = PaintingBinding.instance.imageCache;
  imageCache.maximumSize = 200;
  imageCache.maximumSizeBytes = 64 << 20;

  IstDateTimeHelper.initialize();

  // Warm up the Liquid Glass shaders and GPU pipeline in the background so
  // the first glass on screen is real glass instead of a FakeGlass frame.
  // Not awaited: startup must never wait on it.
  if (!isFlutterTestEnv) {
    unawaited(LiquidGlass.precache().catchError((Object _) {}));
  }

  // Initialize Supabase non-blockingly when cloud credentials are configured.
  if (config.isCloudConfigured && !isFlutterTestEnv) {
    try {
      await Supabase.initialize(
        url: config.supabaseUrl,
        publishableKey: config.supabaseAnonKey,
      );
    } catch (_) {
      // Offline cold start: proceed cleanly with local Drift SQLite & cached auth.
    }
  }

  await configureDependencies(config);
  await getIt<DatabaseInitializer>().initialize();
  // Read the first-launch setup flag before the router builds.
  await getIt<BusinessSetupStatus>().refresh();
  await getIt<AuthCubit>().initialize();
  await getIt<AppLockCubit>().syncAccountScope(
    getIt<AuthCubit>().state.user?.id,
  );
  await getIt<AppLockCubit>().initialize();
  await getIt<SyncCubit>().initialize();

  // Initialize offline Android notifications & lock-safe cold-launch deep-link queue
  final notifService = getIt<LocalNotificationService>();
  await notifService.initialize(
    onDeepLinkTap: (route) => getIt<AppLockCubit>().queueDeepLinkRoute(route),
  );
  final launchRoute = await notifService.consumeLaunchRoute();
  if (launchRoute != null) {
    getIt<AppLockCubit>().queueDeepLinkRoute(launchRoute);
  }
  getIt<NotificationRefreshCoordinator>().triggerBackgroundRefresh();

  getIt<AppLogger>().info(
    'Bootstrapped flavor=${config.flavor.name}, db=${config.databaseName}',
  );

  runApp(BusinessManagerApp(config: config));
}
