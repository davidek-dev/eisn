import 'package:material_ui/material_ui.dart';

/// The eisn. wordmark: lowercase, thin, with the dot in the accent color.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size});

  final double? size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.textTheme.displayMedium!;
    final style = size == null ? base : base.copyWith(fontSize: size);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: 'eisn', style: style),
          TextSpan(
            text: '.',
            style: style.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
      semanticsLabel: 'eisn.',
    );
  }
}
