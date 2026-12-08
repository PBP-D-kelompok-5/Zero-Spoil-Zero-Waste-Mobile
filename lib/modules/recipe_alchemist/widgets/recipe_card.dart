import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/pn/pn_widgets.dart';
import '../models/recipe.dart';
import 'recipe_tag.dart';
import 'recipe_thumbnail.dart';

/// Kartu satu resep di daftar Koleksi Saya, Komunitas, dan hasil lokal pencarian.
/// Ketuk kartu untuk membuka detail ([onTap]).
class RecipeCard extends StatelessWidget {
  const RecipeCard({
    super.key,
    required this.recipe,
    this.onTap,
    this.showAuthor = true,
  });

  final Recipe recipe;
  final VoidCallback? onTap;

  /// Sembunyikan "oleh ..." di Koleksi Saya, karena semuanya milik sendiri.
  final bool showAuthor;

  static const _previewCount = 3;

  String get _ingredientPreview {
    final items = recipe.ingredientList;
    final shown = items.take(_previewCount).join(' · ');
    return items.length > _previewCount ? '$shown …' : shown;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final time = recipe.cookTimeLabel;
    final diet = recipe.dietLabel;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        customBorder: theme.cardTheme.shape,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (recipe.hasImage)
                RecipeThumbnail(url: recipe.imageUrl)
              else
                PnHalftone(illustration: 'recipe_alchemist', color: palette.hex, size: 72),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.title,
                      style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (showAuthor && recipe.username.isNotEmpty)
                      Text(
                        'oleh ${recipe.username}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.muted,
                        ),
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (time != null)
                          RecipeTag(label: time, icon: Icons.timer_outlined),
                        if (diet != null) RecipeTag(label: diet),
                        if (recipe.isFromSpoonacular)
                          RecipeTag(
                            label: recipe.source.label,
                            color: palette.frost,
                          ),
                        if (recipe.isOwner)
                          RecipeTag(
                            label: recipe.isPublic ? 'Publik' : 'Pribadi',
                            icon: recipe.isPublic
                                ? Icons.public
                                : Icons.lock_outline,
                            color: palette.ecto,
                          ),
                      ],
                    ),
                    if (recipe.matched.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Cocok: ${recipe.matched.join(', ')}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.ecto,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (recipe.ingredientList.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        _ingredientPreview,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.muted,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
