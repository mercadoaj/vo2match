import 'package:material_ui/material_ui.dart';

import '../config/theme.dart';
import '../models/discover_show_me.dart';

/// Single-select: Women / Men / Everyone (Discover show-me preference).
class ShowMePicker extends StatelessWidget {
  const ShowMePicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = DiscoverShowMe.normalize(value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Show me on Discover',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          'Athletes only — this filters who you swipe on, not who you are.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Vo2Colors.inkSoft,
              ),
        ),
        const SizedBox(height: 12),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(
              value: DiscoverShowMe.women,
              label: Text('Women'),
            ),
            ButtonSegment(
              value: DiscoverShowMe.men,
              label: Text('Men'),
            ),
            ButtonSegment(
              value: DiscoverShowMe.everyone,
              label: Text('Everyone'),
            ),
          ],
          selected: {selected},
          onSelectionChanged: (next) {
            if (next.isEmpty) return;
            onChanged(next.first);
          },
          style: ButtonStyle(
            foregroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return Colors.white;
              }
              return Vo2Colors.ink;
            }),
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return Vo2Colors.heart;
              }
              return Vo2Colors.creamDeep;
            }),
          ),
        ),
      ],
    );
  }
}
