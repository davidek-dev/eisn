/// How the navigation bar marks the selected tab.
///
/// Several candidates exist while the owner picks one on the phone with the
/// debug selector (`HighlightStylePicker`); the others go once the choice
/// is made. All ride the same spring, with the same haptics and icon pop.
enum NavHighlightStyle {
  /// A: floating frosted-glass bar; a brighter glass lens springs between
  /// tabs and stretches with speed. The selected icon turns accent.
  glass('A glass'),

  /// B: glass bar in five segments; the selected one is lit from its
  /// bottom edge by an accent light that spills into its neighbours while
  /// it moves. The selected icon turns accent.
  backlit('B light'),

  /// C: the accent dot of the eisn. wordmark travels under the selected
  /// icon and draws out into a drop while it moves. The selected icon is
  /// at full contrast, the others muted.
  dot('C dot'),

  /// D: the dot-matrix block on a flat bar, kept for comparison.
  dotMatrix('D matrix');

  const NavHighlightStyle(this.label);

  /// Short name for the debug selector. Not user-facing, not localized.
  final String label;

  /// Whether the bar floats as frosted glass over the content.
  bool get isGlass => this != dotMatrix;
}
