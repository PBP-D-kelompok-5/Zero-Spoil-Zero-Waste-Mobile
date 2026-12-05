import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';

/// Label kecil bergaris tepi: waktu masak, diet, asal resep, status publik/pribadi.
class RecipeTag extends StatelessWidget {
  const RecipeTag({super.key, required this.label, this.icon, this.color});

  final String label;
  final IconData? icon;

  /// Warna garis dan teks; default memakai warna teks redup tema.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? PnPalette.of(context).muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: tint),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: tint),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: tint),
          ),
        ],
      ),
    );
  }
}
