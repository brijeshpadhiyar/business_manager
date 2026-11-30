import 'package:business_manager/core/design_system/app_theme.dart';
import 'package:business_manager/core/widgets/app_confirm_changes.dart';
import 'package:business_manager/l10n/generated/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<BuildContext> pumpHost(WidgetTester tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (c) {
              ctx = c;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    return ctx;
  }

  testWidgets('shows rows, old → new and warnings; Confirm returns true', (
    tester,
  ) async {
    final ctx = await pumpHost(tester);
    final result = AppConfirmChanges.show(
      ctx,
      title: 'Save lot?',
      rows: const [
        ConfirmRow('Lot', 'L-101'),
        ConfirmRow.diff('Qty', '120', '150'),
      ],
      warnings: const ['Uses all stock'],
    );
    await tester.pumpAndSettle();

    expect(find.text('Save lot?'), findsOneWidget);
    expect(find.text('L-101'), findsOneWidget);
    expect(find.textContaining('150', findRichText: true), findsOneWidget);
    expect(find.text('• Uses all stock'), findsOneWidget);

    await tester.tap(find.byKey(AppConfirmChanges.confirmKey));
    await tester.pumpAndSettle();
    expect(await result, isTrue);
  });

  testWidgets('Cancel returns false', (tester) async {
    final ctx = await pumpHost(tester);
    final result = AppConfirmChanges.show(
      ctx,
      title: 'Save?',
      rows: const [ConfirmRow('A', 'B')],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AppConfirmChanges.cancelKey));
    await tester.pumpAndSettle();
    expect(await result, isFalse);
  });

  testWidgets('showDiff with no changes returns false without a dialog', (
    tester,
  ) async {
    final ctx = await pumpHost(tester);
    final result = await AppConfirmChanges.showDiff(
      ctx,
      title: 'Save?',
      rows: const [ConfirmRow.diff('Qty', '5', '5')],
    );
    expect(result, isFalse);
    await tester.pump(const Duration(seconds: 4));
    expect(find.byKey(AppConfirmChanges.confirmKey), findsNothing);
  });
}
