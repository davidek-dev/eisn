import 'package:material_ui/material_ui.dart';

import '../tokens.dart';
import 'eisn_button.dart';

/// Asks the user to confirm. Returns true on confirm, false on cancel and
/// null when dismissed. With [destructive] the confirm button is the
/// accent-outlined destructive variant, so the main fill is not spent on
/// removing something.
Future<bool?> showEisnDialog({
  required BuildContext context,
  required String title,
  required String confirmLabel,
  required String cancelLabel,
  String? body,
  bool destructive = false,
}) {
  return showDialog<bool>(
    context: context,
    builder: (context) => EisnDialog(
      title: title,
      body: body,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      destructive: destructive,
      onConfirm: () => Navigator.of(context).pop(true),
      onCancel: () => Navigator.of(context).pop(false),
    ),
  );
}

/// The content of [showEisnDialog], usable on its own in tests and
/// galleries.
class EisnDialog extends StatelessWidget {
  const EisnDialog({
    required this.title,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.onConfirm,
    required this.onCancel,
    this.body,
    this.destructive = false,
    super.key,
  });

  final String title;
  final String? body;
  final String confirmLabel;
  final String cancelLabel;
  final bool destructive;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final body = this.body;
    return Dialog(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.l),
        side: BorderSide(color: scheme.outlineVariant, width: Sizes.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.titleLarge),
            ),
            if (body != null) ...[
              const SizedBox(height: Space.s),
              // Scrolls on its own, so the buttons stay reachable at large
              // text sizes and in landscape.
              Flexible(
                child: SingleChildScrollView(
                  child: Text(body, style: theme.textTheme.bodyMedium),
                ),
              ),
            ],
            const SizedBox(height: Space.l),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                EisnButton(
                  label: cancelLabel,
                  variant: EisnButtonVariant.text,
                  onPressed: onCancel,
                ),
                EisnButton(
                  label: confirmLabel,
                  variant: destructive
                      ? EisnButtonVariant.destructive
                      : EisnButtonVariant.filled,
                  onPressed: onConfirm,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
