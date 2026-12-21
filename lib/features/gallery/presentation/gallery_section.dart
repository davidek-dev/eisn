import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';

/// A titled block of the gallery with [children] spaced evenly.
class GallerySection extends StatelessWidget {
  const GallerySection({
    required this.title,
    required this.children,
    super.key,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          for (final child in children) ...[
            const SizedBox(height: Space.m),
            child,
          ],
        ],
      ),
    );
  }
}

/// A small caption above a sample, naming the variant or state.
class GalleryCaption extends StatelessWidget {
  const GalleryCaption(this.text, {required this.child, super.key});

  final String text;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: Space.xs),
        child,
      ],
    );
  }
}
