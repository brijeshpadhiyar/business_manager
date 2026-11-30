import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/utils/app_date_time_formatter.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:business_manager/core/widgets/app_divider.dart';
import 'package:material_ui/material_ui.dart';

/// One chronological IST-day bucket returned by [AppDateGrouping.groupByIstDay].
@immutable
final class AppDateGroup<T> {
  const AppDateGroup({
    required this.istDate,
    required this.sampleTimestampUtcMillis,
    required this.items,
  });

  final String istDate;
  final int sampleTimestampUtcMillis;
  final List<T> items;
}

/// Pure helpers for grouping chronological ledger items by `Asia/Kolkata` date.
abstract final class AppDateGrouping {
  static List<AppDateGroup<T>> groupByIstDay<T>(
    List<T> items,
    int Function(T item) timestampUtcMillis,
  ) {
    final buckets = <String, List<T>>{};
    final sampleTs = <String, int>{};
    for (final item in items) {
      final ts = timestampUtcMillis(item);
      final key = IstDateTimeHelper.toIstBusinessDate(ts);
      buckets.putIfAbsent(key, () => <T>[]).add(item);
      sampleTs.putIfAbsent(key, () => ts);
    }
    return [
      for (final entry in buckets.entries)
        AppDateGroup<T>(
          istDate: entry.key,
          sampleTimestampUtcMillis: sampleTs[entry.key]!,
          items: entry.value,
        ),
    ];
  }

  /// Formats [istDate] (`YYYY-MM-DD`) into **Today**, **Yesterday**, or a
  /// localized calendar date.
  static String formatDayHeading(
    BuildContext context, {
    required String istDate,
    required int sampleTimestampUtcMillis,
    int? nowUtcMillis,
  }) {
    final l10n = context.l10n;
    final nowMs = nowUtcMillis ?? IstDateTimeHelper.nowUtcMillis();
    final todayIst = IstDateTimeHelper.toIstBusinessDate(nowMs);
    if (istDate == todayIst) {
      return l10n.reportPresetToday;
    }
    final yesterdayMs = nowMs - const Duration(days: 1).inMilliseconds;
    final yesterdayIst = IstDateTimeHelper.toIstBusinessDate(yesterdayMs);
    if (istDate == yesterdayIst) {
      return l10n.reportPresetYesterday;
    }
    final locale = Localizations.localeOf(context).languageCode;
    return AppDateTimeFormatter.formatDate(
      sampleTimestampUtcMillis,
      locale: locale,
    );
  }
}

/// Crisp chronological day section header for ledgers and activity timelines.
final class AppDateGroupHeader extends StatelessWidget {
  const AppDateGroupHeader({
    super.key,
    required this.label,
    this.trailing,
  });

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final d = context.density;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.only(top: d.sm, bottom: d.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.25,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          SizedBox(height: d.xxs),
          const AppDivider(),
        ],
      ),
    );
  }
}
