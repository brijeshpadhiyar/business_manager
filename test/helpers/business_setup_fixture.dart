import 'package:business_manager/core/database/app_database.dart';

/// Marks first-launch business setup as done, so full-app widget tests open
/// on the dashboard instead of the business setup screen.
Future<void> markBusinessConfigured(AppDatabase db) => db.customStatement(
  "UPDATE business_profile SET is_configured = 1, "
  "name_en = 'Business Manager', name_gu = 'Business Manager' "
  "WHERE id = 'default'",
);
