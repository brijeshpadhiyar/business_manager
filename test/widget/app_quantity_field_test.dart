import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/design_system/app_theme.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/l10n/generated/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) {
  return MediaQuery(
    data: const MediaQueryData(size: Size(400, 800)),
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: child)),
    ),
  );
}

void main() {
  group('AppQuantityField', () {
    testWidgets('tapping + and - steps and clamps between minValue and maxValue', (
      tester,
    ) async {
      final controller = TextEditingController(text: '2');
      addTearDown(controller.dispose);
      String? lastChanged;

      await tester.pumpWidget(
        _wrap(
          AppQuantityField(
            controller: controller,
            label: 'Qty',
            minValue: 1,
            maxValue: 3,
            onChanged: (v) => lastChanged = v,
          ),
        ),
      );

      final addBtn = find.byIcon(AppIcons.add);
      final decBtn = find.byIcon(AppIcons.decrement);

      await tester.tap(addBtn);
      await tester.pump();
      expect(controller.text, '3');
      expect(lastChanged, '3');

      // At maxValue (3), tapping + does not exceed 3.
      await tester.tap(addBtn);
      await tester.pump();
      expect(controller.text, '3');

      await tester.tap(decBtn);
      await tester.pump();
      expect(controller.text, '2');

      await tester.tap(decBtn);
      await tester.pump();
      expect(controller.text, '1');

      // At minValue (1), tapping - does not go below 1.
      await tester.tap(decBtn);
      await tester.pump();
      expect(controller.text, '1');
    });

    testWidgets('long-pressing + repeats continuously', (tester) async {
      final controller = TextEditingController(text: '1');
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrap(
          AppQuantityField(
            controller: controller,
            label: 'Qty',
            minValue: 1,
            maxValue: 50,
          ),
        ),
      );

      final addCenter = tester.getCenter(find.byIcon(AppIcons.add));
      final gesture = await tester.startGesture(addCenter);
      // Trigger long press + several 120ms repeat ticks.
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      await gesture.up();
      await tester.pump();

      final val = int.tryParse(controller.text) ?? 0;
      expect(val, greaterThan(3));
    });

    testWidgets('stepper updates FormField validation state immediately', (
      tester,
    ) async {
      final controller = TextEditingController(text: '0');
      final formKey = GlobalKey<FormState>();
      final fieldKey = GlobalKey<FormFieldState<String>>();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrap(
          Form(
            key: formKey,
            child: AppQuantityField(
              fieldKey: fieldKey,
              controller: controller,
              label: 'Qty',
              minValue: 0,
              maxValue: 10,
              validator: (v) {
                final n = int.tryParse(v ?? '') ?? 0;
                return n <= 0 ? 'Must be positive' : null;
              },
            ),
          ),
        ),
      );

      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Must be positive'), findsOneWidget);

      await tester.tap(find.byIcon(AppIcons.add));
      await tester.pump();
      expect(controller.text, '1');
      expect(formKey.currentState!.validate(), isTrue);
    });
  });
}
