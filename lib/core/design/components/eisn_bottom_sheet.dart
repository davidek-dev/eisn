import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../tokens.dart';

/// Shows a modal bottom sheet in the eisn. style: the surface colour, a
/// rounded top, a drag handle, and content that stays clear of the system
/// bars and the keyboard.
///
/// The sheet is dismissed by dragging, by tapping outside and by the back
/// gesture. [builder] gets the sheet's context; pop it to close with a
/// result.
Future<T?> showEisnBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final scheme = Theme.of(context).colorScheme;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: scheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
    ),
    clipBehavior: Clip.antiAlias,
    sheetAnimationStyle: AnimationStyle(
      duration: Motion.of(context, Motion.slow),
      reverseDuration: Motion.of(context, Motion.base),
      curve: Motion.enter,
      reverseCurve: Motion.exit,
    ),
    builder: (context) => EisnSheetBody(child: builder(context)),
  );
}

/// The content frame of [showEisnBottomSheet]: handle on top, padding
/// around [child], and room for the keyboard and the system bars.
class EisnSheetBody extends StatelessWidget {
  const EisnSheetBody({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.viewInsetsOf(context);
    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: insets.bottom),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _DragHandle(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.l,
                Space.s,
                Space.l,
                Space.l,
              ),
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

class _DragHandle extends StatelessWidget {
  const _DragHandle();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.only(top: Space.m),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(Radii.pill),
            ),
            child: const SizedBox(
              width: Sizes.sheetHandleWidth,
              height: Sizes.sheetHandleHeight,
            ),
          ),
        ),
      ),
    );
  }
}
