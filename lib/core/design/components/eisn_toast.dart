import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../nav_glass.dart';
import '../tokens.dart';
import 'eisn_button.dart';

/// Shows a short message in frosted glass above the bottom of the screen,
/// with an optional action such as "undo". Without an action it hides
/// itself after [Motion.toast], unless a screen reader is in use; with an
/// action it stays until the action is used or the toast is dismissed.
/// Returns the controller to hide it. [onAction] needs an [actionLabel].
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showEisnToast(
  BuildContext context, {
  required String message,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  assert(
    onAction == null || actionLabel != null,
    'onAction needs an actionLabel',
  );
  final messenger = ScaffoldMessenger.of(context);
  return messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.all(Space.l),
      duration: Motion.toast,
      // Stays while an action is offered or a screen reader is in use, so
      // the action can still be reached.
      persist: onAction != null || MediaQuery.accessibleNavigationOf(context),
      content: _ToastBody(
        message: message,
        actionLabel: actionLabel,
        onAction: onAction == null
            ? null
            : () {
                messenger.hideCurrentSnackBar();
                onAction();
              },
      ),
    ),
  );
}

class _ToastBody extends StatelessWidget {
  const _ToastBody({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  static final ImageFilter _blur = ImageFilter.blur(
    sigmaX: Glass.blur,
    sigmaY: Glass.blur,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glass = GlassColors.of(theme.brightness);
    final radius = BorderRadius.circular(Radii.l);
    return Semantics(
      liveRegion: true,
      container: true,
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: _blur,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: glass.fill,
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: BorderSide(color: glass.edgeLow, width: Sizes.hairline),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.only(left: Space.l, right: Space.s),
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: Space.m),
                      child: Text(message, style: theme.textTheme.bodyLarge),
                    ),
                  ),
                  if (actionLabel != null && onAction != null)
                    EisnButton(
                      label: actionLabel!,
                      variant: EisnButtonVariant.text,
                      size: EisnButtonSize.small,
                      onPressed: onAction,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
