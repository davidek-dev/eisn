import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// A surface with a hairline outline, the container of most content.
///
/// Without [onTap] it is static. With [onTap] the whole card is one
/// tap target of at least [Sizes.tapTarget] and announces itself as a
/// button.
class EisnCard extends StatelessWidget {
  const EisnCard({
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(Space.l),
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.l),
      side: BorderSide(color: scheme.outlineVariant, width: Sizes.hairline),
    );
    final content = Padding(padding: padding, child: child);
    return Material(
      color: scheme.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : MergeSemantics(
              child: Semantics(
                button: true,
                container: true,
                child: InkWell(
                  onTap: onTap,
                  customBorder: shape,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: Sizes.tapTarget,
                    ),
                    child: content,
                  ),
                ),
              ),
            ),
    );
  }
}
