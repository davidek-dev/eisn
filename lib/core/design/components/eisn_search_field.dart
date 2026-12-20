import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../glyphs.dart';
import '../icons.dart';
import '../tokens.dart';
import 'eisn_icon_button.dart';
import 'eisn_text_field.dart';

/// A search box: a magnifier in front, a clear button once there is text.
/// [label] names it for screen readers and floats like any field label.
class EisnSearchField extends StatefulWidget {
  const EisnSearchField({
    required this.label,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<EisnSearchField> createState() => _EisnSearchFieldState();
}

class _EisnSearchFieldState extends State<EisnSearchField> {
  TextEditingController? _own;

  TextEditingController get _controller =>
      widget.controller ?? (_own ??= TextEditingController());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _controller,
      builder: (context, value, _) => EisnTextField(
        label: widget.label,
        controller: _controller,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        textInputAction: TextInputAction.search,
        prefix: Padding(
          padding: const EdgeInsets.all(Space.m),
          child: EisnIcon(
            EisnGlyphs.search,
            color: scheme.onSurfaceVariant,
            size: Sizes.icon,
          ),
        ),
        suffix: value.text.isEmpty
            ? null
            : EisnIconButton(
                icon: EisnGlyphs.close,
                label: l10n.commonClear,
                onPressed: _clear,
              ),
      ),
    );
  }
}
