import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/pn/pn_widgets.dart';

/// Foto resep dari Spoonacular. Bila gagal dimuat, diganti ikon polos.
class RecipeThumbnail extends StatelessWidget {
  const RecipeThumbnail({super.key, required this.url, this.size = 72});

  final String url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: palette.line.withValues(alpha: 0.6), width: 1.5),
      ),
      child: ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => PnHalftone(
          illustration: 'recipe_alchemist',
          color: palette.hex,
          size: size,
        ),
      ),
      ),
    );
  }
}
