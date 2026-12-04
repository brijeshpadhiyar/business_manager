import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/widgets/app_glass_popup_menu.dart';
import 'package:business_manager/core/widgets/app_liquid_glass.dart';
import 'package:material_ui/material_ui.dart';

/// Type-safe Material 3 dropdown field with frosted glass popup menu,
/// synchronized controlled value, validation, disabled support, and clean
/// bilingual text display.
final class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    this.fieldKey,
    required this.label,
    required this.items,
    required this.itemLabelBuilder,
    this.value,
    this.hint,
    this.errorText,
    this.onChanged,
    this.validator,
    this.autovalidateMode,
    this.enabled = true,
  });

  final GlobalKey<FormFieldState<T>>? fieldKey;
  final String label;
  final List<T> items;
  final String Function(T item) itemLabelBuilder;
  final T? value;
  final String? hint;
  final String? errorText;
  final ValueChanged<T?>? onChanged;
  final FormFieldValidator<T>? validator;
  final AutovalidateMode? autovalidateMode;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final safeValue = value != null && items.contains(value) ? value : null;
    final liquid = AppLiquidGlass.controlUsesGlass(context);

    final formField = _ControlledDropdownField<T>(
      fieldKey: fieldKey,
      value: safeValue,
      items: items,
      itemLabelBuilder: itemLabelBuilder,
      label: label,
      hint: hint,
      errorText: errorText,
      onChanged: onChanged,
      validator: validator,
      autovalidateMode:
          autovalidateMode ??
          (validator != null ? AutovalidateMode.onUserInteraction : null),
      enabled: enabled,
      liquid: liquid,
    );

    if (!liquid) return formField;
    return AppLiquidGlass(
      role: AppLiquidGlassRole.control,
      borderRadius: context.density.radiusMdBorder.topLeft.x,
      child: formField,
    );
  }
}

final class _ControlledDropdownField<T> extends StatefulWidget {
  const _ControlledDropdownField({
    this.fieldKey,
    required this.value,
    required this.items,
    required this.itemLabelBuilder,
    required this.label,
    required this.hint,
    required this.errorText,
    required this.onChanged,
    required this.validator,
    required this.autovalidateMode,
    required this.enabled,
    required this.liquid,
  });

  final GlobalKey<FormFieldState<T>>? fieldKey;
  final T? value;
  final List<T> items;
  final String Function(T item) itemLabelBuilder;
  final String label;
  final String? hint;
  final String? errorText;
  final ValueChanged<T?>? onChanged;
  final FormFieldValidator<T>? validator;
  final AutovalidateMode? autovalidateMode;
  final bool enabled;
  final bool liquid;

  @override
  State<_ControlledDropdownField<T>> createState() =>
      _ControlledDropdownFieldState<T>();
}

final class _ControlledDropdownFieldState<T>
    extends State<_ControlledDropdownField<T>> {
  late final GlobalKey<FormFieldState<T>> _internalKey =
      widget.fieldKey ?? GlobalKey<FormFieldState<T>>();
  final FocusNode _focusNode = FocusNode();
  bool _focused = false;
  bool _menuOpen = false;

  @override
  void didUpdateWidget(covariant _ControlledDropdownField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final state = _internalKey.currentState;
        if (state != null && state.value != widget.value) {
          state.didChange(widget.value);
        }
      });
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _openMenu(
    BuildContext triggerContext,
    FormFieldState<T> fieldState,
  ) async {
    if (!widget.enabled || widget.items.isEmpty) return;
    _focusNode.requestFocus();
    setState(() => _menuOpen = true);
    try {
      final result = await showAppGlassPopupMenu<T>(
        context: triggerContext,
        matchAnchorWidth: true,
        items: [
          for (final item in widget.items)
            AppGlassMenuItem<T>(
              value: item,
              label: widget.itemLabelBuilder(item),
              selected: item == widget.value,
            ),
        ],
      );
      if (!mounted || result == null) return;
      fieldState.didChange(result.value);
      widget.onChanged?.call(result.value);
    } finally {
      if (mounted) {
        setState(() => _menuOpen = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.surfaceTokens;
    final d = context.density;
    final effectiveError = widget.errorText;

    return FormField<T>(
      key: _internalKey,
      initialValue: widget.value,
      validator: widget.validator,
      autovalidateMode: widget.autovalidateMode,
      enabled: widget.enabled,
      builder: (fieldState) {
        final displayError = effectiveError ?? fieldState.errorText;
        final current = widget.value;
        final hasSelection =
            current != null && widget.items.contains(current);
        final displayText = hasSelection
            ? widget.itemLabelBuilder(current as T)
            : null;

        return Builder(
          builder: (triggerContext) => Focus(
            focusNode: _focusNode,
            canRequestFocus: widget.enabled,
            onFocusChange: (hasFocus) {
              if (_focused != hasFocus) {
                setState(() => _focused = hasFocus);
              }
            },
            child: Semantics(
              button: true,
              enabled: widget.enabled,
              label: widget.label,
              value: displayText ?? widget.hint,
              child: InkWell(
                borderRadius: d.radiusMdBorder,
                onTap: widget.enabled
                    ? () => _openMenu(triggerContext, fieldState)
                    : null,
                child: InputDecorator(
                  isFocused: _focused || _menuOpen,
                  isEmpty: !hasSelection,
                  decoration: InputDecoration(
                    labelText: widget.label,
                    hintText: widget.hint,
                    errorText: displayError,
                    enabled: widget.enabled,
                    fillColor: widget.liquid
                        ? Colors.transparent
                        : tokens.inputGlassFill,
                    suffixIcon: Icon(
                      AppIcons.expandMore,
                      size: d.iconMd,
                      color: widget.enabled
                          ? theme.colorScheme.onSurfaceVariant
                          : theme.colorScheme.onSurface.withValues(alpha: 0.38),
                    ),
                  ),
                  child: hasSelection
                      ? Text(
                          displayText!,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: widget.enabled
                                ? theme.colorScheme.onSurface
                                : theme.colorScheme.onSurface.withValues(
                                    alpha: 0.38,
                                  ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
