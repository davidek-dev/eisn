import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../glyphs.dart';
import '../icons.dart';
import '../tokens.dart';
import 'eisn_icon_button.dart';

/// What an [EisnBanner] says. Only neutral tones and the accent are used:
/// the icon and the spoken prefix carry the meaning, never the colour.
enum EisnBannerKind { info, success, warning, error }

/// An inline message inside a screen. Warnings and errors are outlined in
/// the accent. Pass [onDismiss] to add a close button.
class EisnBanner extends StatelessWidget {
  const EisnBanner({
    required this.kind,
    required this.message,
    this.title,
    this.onDismiss,
    this.dismissLabel,
    super.key,
  });

  final EisnBannerKind kind;
  final String message;
  final String? title;
  final VoidCallback? onDismiss;

  /// Spoken label of the close button. Needed with [onDismiss].
  final String? dismissLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final (icon, word) = switch (kind) {
      EisnBannerKind.info => (EisnGlyphs.info, l10n.commonBannerInfo),
      EisnBannerKind.success => (EisnGlyphs.check, l10n.commonBannerSuccess),
      EisnBannerKind.warning => (EisnGlyphs.alert, l10n.commonBannerWarning),
      EisnBannerKind.error => (EisnGlyphs.error, l10n.commonBannerError),
    };
    final loud = kind == EisnBannerKind.warning || kind == EisnBannerKind.error;
    final tint = loud ? scheme.primary : scheme.onSurfaceVariant;
    final title = this.title;

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.m),
          side: BorderSide(
            color: loud ? scheme.primary : scheme.outlineVariant,
            width: kind == EisnBannerKind.error
                ? Sizes.controlStroke
                : Sizes.hairline,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: Space.xxs),
              child: EisnIcon(icon, color: tint, size: Sizes.icon),
            ),
            const SizedBox(width: Space.m),
            Expanded(
              child: Semantics(
                container: true,
                liveRegion: kind == EisnBannerKind.error,
                label: [word, ?title, message].join(', '),
                excludeSemantics: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null)
                      Text(title, style: theme.textTheme.titleLarge),
                    Text(message, style: theme.textTheme.bodyLarge),
                  ],
                ),
              ),
            ),
            if (onDismiss != null)
              EisnIconButton(
                icon: EisnGlyphs.close,
                label: dismissLabel ?? l10n.commonClose,
                onPressed: onDismiss,
              ),
          ],
        ),
      ),
    );
  }
}
