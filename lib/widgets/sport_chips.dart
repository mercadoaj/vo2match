import 'package:material_ui/material_ui.dart';

import '../config/theme.dart';
import '../data/sports.dart';

/// Multi-select tappable word blocks for sports / activities.
class SportChipPicker extends StatelessWidget {
  const SportChipPicker({
    super.key,
    required this.selected,
    required this.onChanged,
    this.options = kSportChips,
  });

  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;
  final List<String> options;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final sport in options)
          _SportChip(
            label: sport,
            selected: selected.contains(sport),
            onTap: () {
              final next = {...selected};
              if (next.contains(sport)) {
                next.remove(sport);
              } else {
                next.add(sport);
              }
              onChanged(next);
            },
          ),
      ],
    );
  }
}

/// Read-only chips shown on Discover cards and Me / profile screens.
class SportChipDisplay extends StatelessWidget {
  const SportChipDisplay({
    super.key,
    required this.sports,
    this.compact = false,
    this.maxVisible,
  });

  final List<String> sports;
  final bool compact;
  final int? maxVisible;

  @override
  Widget build(BuildContext context) {
    if (sports.isEmpty) {
      return Text(
        'No sports yet',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Vo2Colors.inkSoft,
            ),
      );
    }

    final visible = maxVisible == null
        ? sports
        : sports.take(maxVisible!).toList();
    final overflow =
        maxVisible == null ? 0 : (sports.length - visible.length).clamp(0, 99);

    return Wrap(
      spacing: compact ? 6 : 8,
      runSpacing: compact ? 6 : 8,
      children: [
        for (final sport in visible)
          _SportChip(label: sport, selected: true, readOnly: true, compact: compact),
        if (overflow > 0)
          _SportChip(
            label: '+$overflow',
            selected: false,
            readOnly: true,
            compact: compact,
          ),
      ],
    );
  }
}

class _SportChip extends StatelessWidget {
  const _SportChip({
    required this.label,
    required this.selected,
    this.onTap,
    this.readOnly = false,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool readOnly;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bg = selected ? Vo2Colors.heart : Vo2Colors.creamDeep;
    final fg = selected ? Colors.white : Vo2Colors.ink;

    final child = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: selected ? Vo2Colors.heartDeep : Vo2Colors.line,
        ),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: compact ? 12 : 13,
            ),
      ),
    );

    if (readOnly || onTap == null) return child;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: child,
      ),
    );
  }
}
