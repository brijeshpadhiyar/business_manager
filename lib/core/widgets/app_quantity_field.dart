import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_haptics.dart';
import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/design_system/app_typography.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/widgets/app_icon_button.dart';
import 'package:business_manager/core/widgets/app_text_field.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Numeric quantity input paired with 48dp `-` / `+` stepper buttons for fast
/// shop-floor entry.
final class AppQuantityField extends StatelessWidget {
  const AppQuantityField({
    super.key,
    this.fieldKey,
    required this.controller,
    this.focusNode,
    required this.label,
    this.hint,
    this.helperText,
    this.errorText,
    this.minValue = 0,
    this.maxValue,
    this.step = 1,
    this.enabled = true,
    this.textInputAction = TextInputAction.done,
    this.validator,
    this.onChanged,
  });

  final GlobalKey<FormFieldState<String>>? fieldKey;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String label;
  final String? hint;
  final String? helperText;
  final String? errorText;
  final int minValue;
  final int? maxValue;
  final int step;
  final bool enabled;
  final TextInputAction textInputAction;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;

  int get _currentValue => int.tryParse(controller.text.trim()) ?? 0;

  void _applyDelta(int delta) {
    AppHaptics.selection();
    final rawNext = _currentValue + delta;
    final upper = maxValue;
    final clamped = upper != null
        ? rawNext.clamp(minValue, upper)
        : (rawNext < minValue ? minValue : rawNext);
    final text = '$clamped';
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    onChanged?.call(text);
  }

  @override
  Widget build(BuildContext context) {
    final d = context.density;
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final current = int.tryParse(value.text.trim()) ?? 0;
        final canDecrement = enabled && current > minValue;
        final canIncrement =
            enabled && (maxValue == null || current < maxValue!);

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(top: d.xs),
              child: Container(
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHigh.withValues(
                    alpha: 0.7,
                  ),
                  borderRadius: d.radiusMdBorder,
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: AppIconButton(
                  icon: AppIcons.decrement,
                  tooltip: l10n.uxDecreaseQty,
                  onPressed: canDecrement ? () => _applyDelta(-step) : null,
                ),
              ),
            ),
            SizedBox(width: d.xs),
            Expanded(
              child: AppTextField(
                fieldKey: fieldKey,
                controller: controller,
                focusNode: focusNode,
                label: label,
                hint: hint,
                helperText: helperText,
                errorText: errorText,
                enabled: enabled,
                keyboardType: TextInputType.number,
                textInputAction: textInputAction,
                textAlign: TextAlign.center,
                style: AppTypography.tabular(
                  (theme.textTheme.titleMedium ?? const TextStyle()).copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: validator,
                onChanged: onChanged,
              ),
            ),
            SizedBox(width: d.xs),
            Padding(
              padding: EdgeInsets.only(top: d.xs),
              child: Container(
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHigh.withValues(
                    alpha: 0.7,
                  ),
                  borderRadius: d.radiusMdBorder,
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: AppIconButton(
                  icon: AppIcons.add,
                  tooltip: l10n.uxIncreaseQty,
                  onPressed: canIncrement ? () => _applyDelta(step) : null,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
