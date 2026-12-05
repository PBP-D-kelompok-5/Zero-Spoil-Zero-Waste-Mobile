import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';

/// Foto resep dari Spoonacular. Bila gagal dimuat, diganti ikon polos.
class RecipeThumbnail extends StatelessWidget {
  const RecipeThumbnail({super.key, required this.url, this.size = 72});

  final String url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: size,
          height: size,
          color: palette.raised,
          child: Icon(Icons.restaurant_menu, color: palette.muted),
        ),
      ),
    );
  }
}
