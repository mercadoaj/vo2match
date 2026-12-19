import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../config/theme.dart';

/// Stitch-style top brand row: heart + vo2match • PH.
class BrandHeader extends StatelessWidget {
  const BrandHeader({
    super.key,
    this.trailing,
    this.showHeart = true,
  });

  final Widget? trailing;
  final bool showHeart;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (showHeart) ...[
          const Icon(Icons.favorite, color: Vo2Colors.heart, size: 22),
          const SizedBox(width: 6),
        ],
        Text(
          'vo2match',
          style: GoogleFonts.barlowCondensed(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: Vo2Colors.heart,
            letterSpacing: 0.25,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '• PH',
          style: GoogleFonts.lexend(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Vo2Colors.inkSoft,
          ),
        ),
        const Spacer(),
        ?trailing,
      ],
    );
  }
}

class MvpBadge extends StatelessWidget {
  const MvpBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Vo2Colors.peach,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Vo2Colors.line),
      ),
      child: Text(
        label,
        style: GoogleFonts.lexend(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Vo2Colors.heart,
        ),
      ),
    );
  }
}
