import 'dart:async';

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
/// shop-floor entry. Supports tap-to-step and long-press continuous repeat
/// with acceleration (`1 -> 5 -> 10`).
final class AppQuantityField extends StatefulWidget {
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

  @override
  State<AppQuantityField> createState() => _AppQuantityFieldState();
}

final class _AppQuantityFieldState extends State<AppQuantityField> {
  Timer? _holdDelayTimer;
  Timer? _repeatTimer;
  int _repeatTicks = 0;

  int get _currentValue => int.tryParse(widget.controller.text.trim()) ?? 0;

  @override
  void dispose() {
    _stopRepeat();
    super.dispose();
  }

  void _stopRepeat() {
    _holdDelayTimer?.cancel();
    _holdDelayTimer = null;
    _repeatTimer?.cancel();
    _repeatTimer = null;
    _repeatTicks = 0;
  }

  void _startRepeat(int direction) {
    _stopRepeat();
    _holdDelayTimer = Timer(const Duration(milliseconds: 450), () {
      if (!mounted || !widget.enabled) {
        _stopRepeat();
        return;
      }
      _repeatTimer = Timer.periodic(const Duration(milliseconds: 120), (_) {
        if (!mounted || !widget.enabled) {
          _stopRepeat();
          return;
        }
        final current = _currentValue;
        final canStep = direction < 0
            ? current > widget.minValue
            : (widget.maxValue == null || current < widget.maxValue!);
        if (!canStep) {
          _stopRepeat();
          return;
        }
        _repeatTicks++;
        final multiplier = _repeatTicks >= 16
            ? 10
            : (_repeatTicks >= 8 ? 5 : 1);
        _applyDelta(direction * widget.step * multiplier);
      });
    });
  }

  void _applyDelta(int delta) {
    AppHaptics.selection();
    final rawNext = _currentValue + delta;
    final upper = widget.maxValue;
    final int clamped;
    if (upper != null) {
      final safeUpper = upper < widget.minValue ? widget.minValue : upper;
      clamped = rawNext.clamp(widget.minValue, safeUpper);
    } else {
      clamped = rawNext < widget.minValue ? widget.minValue : rawNext;
    }
    final text = '$clamped';
    widget.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    widget.fieldKey?.currentState?.didChange(text);
    widget.onChanged?.call(text);
  }

  @override
  Widget build(BuildContext context) {
    final d = context.density;
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: widget.controller,
      builder: (context, value, _) {
        final current = int.tryParse(value.text.trim()) ?? 0;
        final canDecrement = widget.enabled && current > widget.minValue;
        final canIncrement =
            widget.enabled &&
            (widget.maxValue == null || current < widget.maxValue!);

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(top: d.xs),
              child: Listener(
                onPointerDown: canDecrement ? (_) => _startRepeat(-1) : null,
                onPointerUp: (_) => _stopRepeat(),
                onPointerCancel: (_) => _stopRepeat(),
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
                    onPressed: canDecrement
                        ? () => _applyDelta(-widget.step)
                        : null,
                  ),
                ),
              ),
            ),
            SizedBox(width: d.xs),
            Expanded(
              child: AppTextField(
                fieldKey: widget.fieldKey,
                controller: widget.controller,
                focusNode: widget.focusNode,
                label: widget.label,
                hint: widget.hint,
                helperText: widget.helperText,
                errorText: widget.errorText,
                enabled: widget.enabled,
                keyboardType: TextInputType.number,
                textInputAction: widget.textInputAction,
                textAlign: TextAlign.center,
                style: AppTypography.tabular(
                  (theme.textTheme.titleMedium ?? const TextStyle()).copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: widget.validator,
                onChanged: widget.onChanged,
              ),
            ),
            SizedBox(width: d.xs),
            Padding(
              padding: EdgeInsets.only(top: d.xs),
              child: Listener(
                onPointerDown: canIncrement ? (_) => _startRepeat(1) : null,
                onPointerUp: (_) => _stopRepeat(),
                onPointerCancel: (_) => _stopRepeat(),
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
                    onPressed: canIncrement
                        ? () => _applyDelta(widget.step)
                        : null,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
