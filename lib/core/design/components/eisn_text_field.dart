import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// A text field in the eisn. style: a floating [label], optional [hint],
/// [helper] and [error] text, [prefix] and [suffix] widgets, and a focus
/// ring in the accent. An [error] replaces the helper and outlines the
/// field in the accent; the message carries the meaning, not the colour.
class EisnTextField extends StatelessWidget {
  const EisnTextField({
    required this.label,
    this.controller,
    this.focusNode,
    this.hint,
    this.helper,
    this.error,
    this.prefix,
    this.suffix,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.enabled = true,
    this.maxLines = 1,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hint;
  final String? helper;
  final String? error;
  final Widget? prefix;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool enabled;
  final int? maxLines;

  OutlineInputBorder _border(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(Radii.m),
    borderSide: BorderSide(color: color, width: width),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final labelStyle = theme.textTheme.bodyLarge!.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final messageStyle = theme.textTheme.labelSmall;

    return TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      obscureText: obscureText,
      maxLines: maxLines,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      cursorColor: scheme.primary,
      style: theme.textTheme.bodyLarge!.copyWith(color: scheme.onSurface),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        errorText: error,
        prefixIcon: prefix,
        suffixIcon: suffix,
        filled: true,
        fillColor: scheme.surface,
        labelStyle: labelStyle,
        floatingLabelStyle: labelStyle.copyWith(color: scheme.onSurface),
        hintStyle: labelStyle,
        helperStyle: messageStyle,
        errorStyle: messageStyle!.copyWith(color: scheme.primary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Space.m,
          vertical: Space.m,
        ),
        enabledBorder: _border(scheme.outlineVariant, Sizes.hairline),
        disabledBorder: _border(scheme.outlineVariant, Sizes.hairline),
        focusedBorder: _border(scheme.primary, Sizes.focusOutline),
        errorBorder: _border(scheme.primary, Sizes.controlStroke),
        focusedErrorBorder: _border(scheme.primary, Sizes.focusOutline),
      ),
    );
  }
}
