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
    this.maxSelected = kMaxSports,
  });

  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;
  final List<String> options;
  final int maxSelected;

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
                if (next.length >= maxSelected) return;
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

    final visible =
        maxVisible == null ? sports : sports.take(maxVisible!).toList();
    final overflow =
        maxVisible == null ? 0 : (sports.length - visible.length).clamp(0, 99);

    return Wrap(
      spacing: compact ? 6 : 8,
      runSpacing: compact ? 6 : 8,
      children: [
        for (final sport in visible)
          _SportChip(
            label: sport,
            selected: false,
            readOnly: true,
            compact: compact,
            outlineStyle: true,
          ),
        if (overflow > 0)
          _SportChip(
            label: '+$overflow',
            selected: false,
            readOnly: true,
            compact: compact,
            outlineStyle: true,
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
    this.outlineStyle = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool readOnly;
  final bool compact;
  final bool outlineStyle;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    if (outlineStyle) {
      bg = Vo2Colors.surface;
      fg = Vo2Colors.ink;
    } else if (selected) {
      bg = Vo2Colors.mint;
      fg = Colors.white;
    } else {
      bg = Vo2Colors.creamDeep;
      fg = Vo2Colors.ink;
    }

    final child = AnimatedContainer(
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOut,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: selected && !outlineStyle ? Vo2Colors.mint : Vo2Colors.line,
        ),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: fg,
              fontWeight: FontWeight.w500,
              fontSize: compact ? 12 : 12,
            ),
      ),
    );

    if (readOnly || onTap == null) return child;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: child,
      ),
    );
  }
}
