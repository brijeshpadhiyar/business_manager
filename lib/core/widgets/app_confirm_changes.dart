import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/widgets/app_button.dart';
import 'package:business_manager/core/widgets/app_dialog.dart';
import 'package:business_manager/core/widgets/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// One line of an [AppConfirmChanges] dialog.
///
/// When [oldValue] is set the row shows `old → new`; otherwise it shows
/// just [value].
final class ConfirmRow {
  const ConfirmRow(this.label, this.value, {this.oldValue});

  /// A row for an edit: shows `old → new`.
  const ConfirmRow.diff(this.label, String old, this.value) : oldValue = old;

  final String label;
  final String value;
  final String? oldValue;

  bool get isChanged => oldValue != null && oldValue != value;
}

/// The one confirmation step every business-data write goes through:
/// the user sees what is about to be saved (or what changes) and nothing
/// is written until they tap Confirm.
abstract final class AppConfirmChanges {
  static const confirmKey = Key('confirm-changes-confirm');
  static const cancelKey = Key('confirm-changes-cancel');

  /// Shows [rows] and returns true only when the user taps Confirm.
  static Future<bool> show(
    BuildContext context, {
    required String title,
    List<ConfirmRow> rows = const [],
    String? message,
    List<String> warnings = const [],
    String? confirmLabel,
    bool isDestructive = false,
  }) async {
    final l10n = context.l10n;
    final result = await AppDialog.showCustom<bool>(
      context,
      builder: (dialogContext) => AppDialog(
        title: title,
        icon: isDestructive ? AppIcons.warning : AppIcons.checklist,
        isDestructive: isDestructive,
        content: _ConfirmContent(
          rows: rows,
          message: message ?? l10n.confirmReviewHint,
          warnings: warnings,
        ),
        actions: [
          AppButton(
            key: cancelKey,
            label: l10n.actionCancel,
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          AppButton(
            key: confirmKey,
            label: confirmLabel ?? l10n.actionConfirm,
            variant: isDestructive
                ? AppButtonVariant.destructive
                : AppButtonVariant.primary,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// For edits. Keeps only rows that changed (and rows without an old
  /// value, such as context lines). When nothing changed it tells the user
  /// and returns false, so no write happens.
  static Future<bool> showDiff(
    BuildContext context, {
    required String title,
    required List<ConfirmRow> rows,
    List<ConfirmRow> info = const [],
    List<String> warnings = const [],
    String? confirmLabel,
    bool isDestructive = false,
  }) async {
    final changed = rows.where((r) => r.isChanged).toList();
    if (changed.isEmpty) {
      AppFeedback.showInfo(context, context.l10n.confirmNoChanges);
      return false;
    }
    return show(
      context,
      title: title,
      rows: [...info, ...changed],
      warnings: warnings,
      confirmLabel: confirmLabel,
      isDestructive: isDestructive,
    );
  }

  /// Text helper so callers can pass nullable values; shows a dash for empty.
  static String text(Object? value) {
    if (value == null) return '—';
    final s = value.toString().trim();
    return s.isEmpty ? '—' : s;
  }
}

final class _ConfirmContent extends StatelessWidget {
  const _ConfirmContent({
    required this.rows,
    required this.message,
    required this.warnings,
  });

  final List<ConfirmRow> rows;
  final String message;
  final List<String> warnings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = context.density;
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          message,
          style: theme.textTheme.bodyMedium?.copyWith(color: muted),
        ),
        if (rows.isNotEmpty) ...[
          SizedBox(height: d.md),
          for (final row in rows)
            Padding(
              padding: EdgeInsets.symmetric(vertical: d.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      row.label,
                      style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                    ),
                  ),
                  SizedBox(width: d.sm),
                  Expanded(flex: 3, child: _value(context, row)),
                ],
              ),
            ),
        ],
        if (warnings.isNotEmpty) ...[
          SizedBox(height: d.md),
          for (final w in warnings)
            Padding(
              padding: EdgeInsets.only(bottom: d.xs),
              child: Text(
                '• $w',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: context.semanticColors.pending,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _value(BuildContext context, ConfirmRow row) {
    final theme = Theme.of(context);
    final strong = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w700,
    );
    if (row.oldValue == null) return Text(row.value, style: strong);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: row.oldValue,
            style: theme.textTheme.bodyMedium?.copyWith(
              decoration: TextDecoration.lineThrough,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const TextSpan(text: '  →  '),
          TextSpan(text: row.value, style: strong),
        ],
      ),
    );
  }
}
