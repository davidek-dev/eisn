import 'package:material_ui/material_ui.dart';

import 'palette.dart';
import 'tokens.dart';
import 'typography.dart';

/// Debug-only mock of a realistic day in the app, drawn in [palette], so
/// palettes can be judged on more than the wordmark dot and the
/// navigation icon.
///
/// It follows the colour roles of [AccentPalette]: the primary for the
/// action, the active state and the run, the secondary for strength and
/// walk breaks, the tertiary for sleep and warm-up. Role colours are never
/// the only cue; every category also has a label. Palettes without a role
/// fall back to the muted foreground.
///
/// The content is fixed sample data, not user-facing strings, so it is not
/// localized. Delete it with the palette picker once a palette is picked.
class PaletteSample extends StatelessWidget {
  const PaletteSample({required this.palette, super.key});

  final AccentPalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final roles = _Roles(
      primary: palette.accent(brightness),
      onPrimary: palette.onPrimary(brightness),
      secondary:
          palette.secondary?.of(brightness).color ?? scheme.onSurfaceVariant,
      tertiary:
          palette.tertiary?.of(brightness).color ?? scheme.onSurfaceVariant,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RunCard(roles: roles),
        const SizedBox(height: Space.m),
        _WeekCard(roles: roles),
        const SizedBox(height: Space.m),
        _StrengthCard(roles: roles),
        const SizedBox(height: Space.m),
        _SleepCard(roles: roles),
      ],
    );
  }
}

/// The colours of the mock in the current mode.
@immutable
class _Roles {
  const _Roles({
    required this.primary,
    required this.onPrimary,
    required this.secondary,
    required this.tertiary,
  });

  final Color primary;
  final Color onPrimary;
  final Color secondary;
  final Color tertiary;
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(Radii.l),
        border: Border.all(color: scheme.outlineVariant, width: Sizes.hairline),
      ),
      child: Padding(padding: const EdgeInsets.all(Space.l), child: child),
    );
  }
}

/// A small coloured dot and a label: the category marker of a card.
class _Category extends StatelessWidget {
  const _Category({required this.color, required this.label, this.trailing});

  final Color color;
  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        SizedBox.square(
          dimension: Space.s,
          child: DecoratedBox(
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: Space.s),
        Text(label, style: text.labelSmall),
        const Spacer(),
        ?trailing,
      ],
    );
  }
}

/// A rounded bar segment, filled (done) or only outlined (planned).
class _Segment extends StatelessWidget {
  const _Segment({required this.color, this.filled = true});

  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: filled ? color : null,
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: color, width: Sizes.hairline),
      ),
      child: const SizedBox(height: Space.s),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label, this.filled = true});

  final Color color;
  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: Space.l,
          child: _Segment(color: color, filled: filled),
        ),
        const SizedBox(width: Space.xs),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label, this.color});

  final String value;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final numbers = NumberTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: numbers.large.copyWith(color: color)),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _RunCard extends StatelessWidget {
  const _RunCard({required this.roles});

  final _Roles roles;

  /// Six runs with walks between, after a warm-up and before a cool-down.
  static const int _repeats = 6;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final numbers = NumberTheme.of(context);

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Category(
            color: roles.primary,
            label: 'run · intervals',
            trailing: Text(
              'week 3 / 12',
              style: numbers.small.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: Space.m),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('32', style: numbers.display),
              const SizedBox(width: Space.s),
              Text('min', style: text.bodyMedium),
            ],
          ),
          const SizedBox(height: Space.m),
          Row(
            children: [
              Expanded(flex: 5, child: _Segment(color: roles.tertiary)),
              for (var i = 0; i < _repeats; i++) ...[
                const SizedBox(width: Space.xxs),
                Expanded(flex: 2, child: _Segment(color: roles.primary)),
                const SizedBox(width: Space.xxs),
                Expanded(
                  child: _Segment(color: roles.secondary, filled: false),
                ),
              ],
              const SizedBox(width: Space.xxs),
              Expanded(flex: 5, child: _Segment(color: roles.tertiary)),
            ],
          ),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.m,
            runSpacing: Space.xs,
            children: [
              _Legend(color: roles.tertiary, label: 'warm-up'),
              _Legend(color: roles.primary, label: 'run 400 m'),
              _Legend(color: roles.secondary, label: 'walk', filled: false),
            ],
          ),
          const SizedBox(height: Space.l),
          Row(
            children: [
              Expanded(
                child: _Metric(
                  value: '4:55',
                  label: 'target /km',
                  color: roles.primary,
                ),
              ),
              const Expanded(
                child: _Metric(value: '6', label: 'reps of 400 m'),
              ),
            ],
          ),
          const SizedBox(height: Space.l),
          Row(
            children: [
              FilledButton(
                onPressed: () {},
                style: FilledButton.styleFrom(
                  backgroundColor: roles.primary,
                  foregroundColor: roles.onPrimary,
                ),
                child: const Text('start run'),
              ),
              const SizedBox(width: Space.l),
              Text(
                'swap session',
                style: text.bodyLarge?.copyWith(color: roles.primary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// What a day of the week holds in the mock.
enum _Day { run, strength, rest }

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.roles});

  final _Roles roles;

  static const List<(String, _Day)> _week = [
    ('m', _Day.run),
    ('t', _Day.strength),
    ('w', _Day.run),
    ('t', _Day.rest),
    ('f', _Day.strength),
    ('s', _Day.run),
    ('s', _Day.rest),
  ];

  /// Index of today; days before it are done.
  static const int _today = 2;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('this week', style: text.titleLarge),
          const SizedBox(height: Space.m),
          Row(
            children: [
              for (final (i, (label, day)) in _week.indexed)
                Expanded(
                  child: Column(
                    children: [
                      SizedBox(
                        height: Space.xxl,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: _DayBar(
                            color: switch (day) {
                              _Day.run => roles.primary,
                              _Day.strength => roles.secondary,
                              _Day.rest => scheme.outlineVariant,
                            },
                            height: switch (day) {
                              _Day.run => Space.xxl,
                              _Day.strength => Space.xl,
                              _Day.rest => Space.xs,
                            },
                            done: i < _today || day == _Day.rest,
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.xs),
                      Text(
                        label,
                        style: text.labelSmall?.copyWith(
                          color: i == _today ? roles.primary : null,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: Space.m),
          Wrap(
            spacing: Space.m,
            runSpacing: Space.xs,
            children: [
              _Legend(color: roles.primary, label: 'run days'),
              _Legend(color: roles.secondary, label: 'strength days'),
              _Legend(color: roles.primary, label: 'planned', filled: false),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayBar extends StatelessWidget {
  const _DayBar({
    required this.color,
    required this.height,
    required this.done,
  });

  final Color color;
  final double height;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: Space.m,
      height: height,
      decoration: BoxDecoration(
        color: done ? color : null,
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: color, width: Sizes.hairline),
      ),
    );
  }
}

class _StrengthCard extends StatelessWidget {
  const _StrengthCard({required this.roles});

  final _Roles roles;

  /// Exercise, sets, reps and sets done.
  static const List<(String, int, int, int)> _exercises = [
    ('goblet squat', 3, 10, 3),
    ('push-up', 3, 8, 1),
    ('dead bug', 2, 12, 0),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final numbers = NumberTheme.of(context);

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Category(
            color: roles.secondary,
            label: 'strength · 25 min',
            trailing: Text('4 / 8 sets', style: numbers.small),
          ),
          for (final (name, sets, reps, done) in _exercises) ...[
            const SizedBox(height: Space.m),
            Row(
              children: [
                Expanded(child: Text(name, style: text.bodyLarge)),
                Text('$sets x $reps', style: numbers.small),
              ],
            ),
            const SizedBox(height: Space.xs),
            Row(
              children: [
                for (var s = 0; s < sets; s++) ...[
                  if (s > 0) const SizedBox(width: Space.xs),
                  SizedBox(
                    width: Space.xl,
                    child: _Segment(color: roles.secondary, filled: s < done),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SleepCard extends StatelessWidget {
  const _SleepCard({required this.roles});

  final _Roles roles;

  /// Last night against the goal of eight hours.
  static const double _ofGoal = 0.9;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final numbers = NumberTheme.of(context);

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Category(color: roles.tertiary, label: 'sleep · last night'),
          const SizedBox(height: Space.s),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('7:12', style: numbers.large),
              const SizedBox(width: Space.s),
              Text('h, goal 8 h', style: text.bodyMedium),
            ],
          ),
          const SizedBox(height: Space.s),
          ClipRRect(
            borderRadius: BorderRadius.circular(Radii.pill),
            child: LinearProgressIndicator(
              value: _ofGoal,
              minHeight: Space.xs,
              color: roles.tertiary,
              backgroundColor: theme.colorScheme.outlineVariant,
            ),
          ),
        ],
      ),
    );
  }
}
