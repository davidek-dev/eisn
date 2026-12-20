import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// A round avatar with the initials of [name]. The name is the spoken
/// label.
class EisnAvatar extends StatelessWidget {
  const EisnAvatar({required this.name, this.size = Sizes.avatar, super.key});

  final String name;
  final double size;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final letters = parts.take(2).map((p) => p.characters.first).join();
    return letters.toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: name,
      image: true,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: theme.colorScheme.outlineVariant,
        ),
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: Text(_initials, style: theme.textTheme.bodyLarge),
          ),
        ),
      ),
    );
  }
}
