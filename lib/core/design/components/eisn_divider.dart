import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// A hairline between list items. [indent] insets the start, for example to
/// line up with the text of a [EisnListTile].
class EisnDivider extends StatelessWidget {
  const EisnDivider({this.indent = 0, super.key});

  final double indent;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Padding(
        padding: EdgeInsetsDirectional.only(start: indent),
        child: SizedBox(
          height: Sizes.hairline,
          width: double.infinity,
          child: ColoredBox(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
    );
  }
}
