import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/pn/pn_widgets.dart';
import '../models/recipe_search.dart';
import 'recipe_tag.dart';
import 'recipe_thumbnail.dart';

/// Kartu hasil Spoonacular: bahan yang sudah ada, bahan yang kurang, dan tombol simpan.
/// Tombol berubah menjadi "Tersimpan" bila resep sudah ada di koleksi.
class SpoonacularRecipeCard extends StatelessWidget {
  const SpoonacularRecipeCard({
    super.key,
    required this.recipe,
    required this.saved,
    required this.saving,
    required this.onSave,
  });

  final SpoonacularRecipe recipe;
  final bool saved;
  final bool saving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final time = recipe.cookTimeLabel;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (recipe.hasImage)
                  RecipeThumbnail(url: recipe.image)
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
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (time != null)
                            RecipeTag(label: time, icon: Icons.timer_outlined),
                          for (final diet in recipe.knownDiets)
                            RecipeTag(label: diet.label),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (recipe.used.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Sudah ada: ${recipe.used.join(', ')}',
                style: theme.textTheme.bodySmall?.copyWith(color: palette.ecto),
              ),
            ],
            if (recipe.missed.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Kurang: ${recipe.missed.join(', ')}',
                style: theme.textTheme.bodySmall?.copyWith(color: palette.ember),
              ),
            ],
            if (recipe.sourceUrl.isNotEmpty) ...[
              const SizedBox(height: 8),
              SelectableText(
                recipe.sourceUrl,
                style: theme.textTheme.bodySmall?.copyWith(color: palette.muted),
              ),
            ],
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: saved
                  ? OutlinedButton.icon(
                      key: Key('recipe-save-${recipe.id}'),
                      onPressed: null,
                      icon: const Icon(Icons.check),
                      label: const Text('Tersimpan'),
                    )
                  : FilledButton.icon(
                      key: Key('recipe-save-${recipe.id}'),
                      style: FilledButton.styleFrom(backgroundColor: palette.hex),
                      onPressed: saving ? null : onSave,
                      icon: saving
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.bookmark_add_outlined),
                      label: Text(saving ? 'Menyimpan…' : 'Simpan'),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
