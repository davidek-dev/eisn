/// A number typed into a log field: [value] is null when the field is empty
/// or [isValid] is false.
typedef ParsedNumber = ({double? value, bool isValid});

/// Reads a decimal number typed by the user. Accepts a comma or a point as
/// the separator. An empty field is valid and has no value.
ParsedNumber parseOptionalDecimal(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return (value: null, isValid: true);
  final value = double.tryParse(trimmed.replaceFirst(',', '.'));
  if (value == null || !value.isFinite) return (value: null, isValid: false);
  return (value: value, isValid: true);
}

/// Reads a whole number typed by the user. An empty field is valid and has
/// no value; "12.5" is not valid.
({int? value, bool isValid}) parseOptionalInt(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return (value: null, isValid: true);
  final value = int.tryParse(trimmed);
  if (value == null) return (value: null, isValid: false);
  return (value: value, isValid: true);
}
