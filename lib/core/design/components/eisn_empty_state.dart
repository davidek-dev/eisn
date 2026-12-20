import 'package:material_ui/material_ui.dart';

import '../icons.dart';
import '../tokens.dart';

/// What a screen shows when there is nothing to list yet: a quiet icon, a
/// short title, one line of explanation and an optional [action], usually
/// a button.
class EisnEmptyState extends StatelessWidget {
  const EisnEmptyState({
    required this.icon,
    required this.title,
    this.body,
    this.action,
    super.key,
  });

  final EisnIconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final body = this.body;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EisnIcon(
              icon,
              color: theme.colorScheme.onSurfaceVariant,
              size: Sizes.emptyIcon,
            ),
            const SizedBox(height: Space.m),
            Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
            ),
            if (body != null) ...[
              const SizedBox(height: Space.s),
              Text(
                body,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ],
            if (action != null) ...[const SizedBox(height: Space.l), action!],
          ],
        ),
      ),
    );
  }
}
