import 'package:material_ui/material_ui.dart';

import '../../../../core/design/components/components.dart';
import '../../../../core/design/tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../gallery_section.dart';

/// Switch, checkbox, radio, segmented control, sliders, stepper and
/// text fields.
class FormSection extends StatefulWidget {
  const FormSection({super.key});

  @override
  State<FormSection> createState() => _FormSectionState();
}

class _FormSectionState extends State<FormSection> {
  bool _switch = true;
  bool _check = true;
  String _radio = 'easy';
  String _segment = 'regular';
  double _slider = 4;
  RangeValues _range = const RangeValues(2, 7);
  int _sets = 3;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GallerySection(
      title: l10n.gallerySectionForm,
      children: [
        EisnSwitch(
          label: l10n.galleryWordSwitch,
          value: _switch,
          onChanged: (v) => setState(() => _switch = v),
        ),
        EisnSwitch(label: l10n.galleryDisabled, value: false, onChanged: null),
        EisnCheckbox(
          label: l10n.galleryWordCheckbox,
          value: _check,
          onChanged: (v) => setState(() => _check = v),
        ),
        EisnCheckbox(
          label: l10n.galleryWordMixed,
          value: null,
          onChanged: (_) {},
        ),
        EisnCheckbox(
          label: l10n.galleryDisabled,
          value: false,
          onChanged: null,
        ),
        for (final (id, label) in [
          ('easy', l10n.galleryChipEasy),
          ('tempo', l10n.galleryChipTempo),
        ])
          EisnRadio<String>(
            value: id,
            groupValue: _radio,
            label: label,
            onChanged: (v) => setState(() => _radio = v),
          ),
        EisnRadio<String>(
          value: 'off',
          groupValue: _radio,
          label: l10n.galleryDisabled,
          onChanged: null,
        ),
        EisnSegmentedControl<String>(
          selected: _segment,
          onChanged: (v) => setState(() => _segment = v),
          segments: [
            EisnSegment(value: 'small', label: l10n.galleryWordSmall),
            EisnSegment(value: 'regular', label: l10n.galleryWordRegular),
            EisnSegment(value: 'large', label: l10n.galleryWordLarge),
          ],
        ),
        GalleryCaption(
          l10n.galleryWordSlider,
          child: EisnSlider(
            value: _slider,
            max: 10,
            divisions: 10,
            label: _slider.round().toString(),
            semanticLabel: l10n.galleryWordSlider,
            semanticFormatter: (v) => v.round().toString(),
            onChanged: (v) => setState(() => _slider = v),
          ),
        ),
        GalleryCaption(
          l10n.galleryWordRange,
          child: EisnRangeSlider(
            values: _range,
            max: 10,
            divisions: 10,
            semanticLabel: l10n.galleryWordRange,
            semanticFormatter: (v) => v.round().toString(),
            onChanged: (v) => setState(() => _range = v),
          ),
        ),
        GalleryCaption(
          l10n.galleryWordSets,
          child: EisnStepper(
            label: l10n.galleryWordSets,
            value: _sets,
            max: 8,
            onChanged: (v) => setState(() => _sets = v),
          ),
        ),
        EisnTextField(
          label: l10n.galleryFieldLabel,
          hint: l10n.galleryFieldHint,
          helper: l10n.galleryFieldHelper,
        ),
        EisnTextField(
          label: l10n.galleryFieldLabel,
          error: l10n.galleryFieldError,
          prefix: Padding(
            padding: const EdgeInsets.all(Space.m),
            child: Text(l10n.galleryUnitDistance),
          ),
        ),
        EisnTextField(label: l10n.galleryDisabled, enabled: false),
        EisnSearchField(label: l10n.gallerySearchLabel),
      ],
    );
  }
}
