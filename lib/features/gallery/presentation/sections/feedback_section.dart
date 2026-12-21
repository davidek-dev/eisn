import 'package:material_ui/material_ui.dart';

import '../../../../core/design/components/components.dart';
import '../../../../core/design/icons.dart';
import '../../../../core/design/tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../gallery_section.dart';

/// Banners, empty state, toast, dialogs, tooltip, skeleton and the
/// progress indicators.
class FeedbackSection extends StatelessWidget {
  const FeedbackSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final kinds = {
      EisnBannerKind.info: l10n.commonBannerInfo,
      EisnBannerKind.success: l10n.commonBannerSuccess,
      EisnBannerKind.warning: l10n.commonBannerWarning,
      EisnBannerKind.error: l10n.commonBannerError,
    };
    return GallerySection(
      title: l10n.gallerySectionFeedback,
      children: [
        for (final MapEntry(:key, :value) in kinds.entries)
          EisnBanner(
            kind: key,
            title: value,
            message: l10n.galleryBannerMessage,
            onDismiss: key == EisnBannerKind.info ? () {} : null,
          ),
        EisnCard(
          child: EisnEmptyState(
            icon: EisnIcons.plan,
            title: l10n.galleryEmptyTitle,
            body: l10n.galleryEmptyBody,
            action: EisnButton(
              label: l10n.galleryEmptyAction,
              variant: EisnButtonVariant.outlined,
              onPressed: () {},
            ),
          ),
        ),
        Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          children: [
            EisnButton(
              label: l10n.galleryShowToast,
              variant: EisnButtonVariant.tonal,
              onPressed: () => showEisnToast(
                context,
                message: l10n.galleryToastMessage,
                actionLabel: l10n.galleryToastAction,
                onAction: () {},
              ),
            ),
            EisnButton(
              label: l10n.galleryShowDialog,
              variant: EisnButtonVariant.tonal,
              onPressed: () => showEisnDialog(
                context: context,
                title: l10n.galleryDialogTitle,
                confirmLabel: l10n.galleryConfirm,
                cancelLabel: l10n.galleryCancel,
              ),
            ),
            EisnButton(
              label: l10n.galleryShowDestructive,
              variant: EisnButtonVariant.destructive,
              onPressed: () => showEisnDialog(
                context: context,
                title: l10n.galleryDialogTitle,
                body: l10n.galleryDialogBody,
                confirmLabel: l10n.galleryDelete,
                cancelLabel: l10n.galleryCancel,
                destructive: true,
              ),
            ),
          ],
        ),
        GalleryCaption(
          l10n.galleryWordTooltip,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: EisnTooltip(
              message: l10n.galleryTooltipMessage,
              child: EisnBadge(label: l10n.galleryWordTooltip),
            ),
          ),
        ),
        GalleryCaption(
          l10n.galleryWordProgress,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const EisnLinearProgress(value: 0.6),
              const SizedBox(height: Space.m),
              const EisnLinearProgress(value: 0.6, dottedRemainder: true),
              const SizedBox(height: Space.m),
              const EisnDottedProgress(value: 0.6),
              const SizedBox(height: Space.m),
              Row(
                children: [
                  const EisnProgressRing(value: 0.6),
                  const SizedBox(width: Space.l),
                  EisnProgressRing(
                    value: 1,
                    child: Text(
                      '5',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        GalleryCaption(
          l10n.galleryWordLoader,
          child: const Align(
            alignment: AlignmentDirectional.centerStart,
            child: EisnDotLoader(),
          ),
        ),
        GalleryCaption(
          l10n.galleryWordSkeleton,
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EisnSkeleton(height: Space.l),
              SizedBox(height: Space.s),
              EisnSkeleton(width: Space.xxxl * 2, height: Space.m),
            ],
          ),
        ),
      ],
    );
  }
}
