import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pn/pn_page.dart';
import '../../widgets/pn/pn_widgets.dart';
import 'models/recipe.dart';
import 'recipe_alchemist_service.dart';
import 'recipe_form_screen.dart';
import 'widgets/recipe_tag.dart';
import 'widgets/recipe_thumbnail.dart';

/// Detail satu resep. Catatan pribadi serta tombol ubah dan hapus hanya muncul bila
/// [Recipe.isOwner] true (server juga tidak mengirim `notes` milik orang lain).
/// Ubah membuka form (`PUT recipes/<id>/`); hapus meminta konfirmasi (`DELETE`).
class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({super.key, required this.recipe});

  /// Data dari daftar, langsung ditampilkan tanpa menunggu server.
  final Recipe recipe;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  late Recipe _recipe;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _recipe = widget.recipe;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _edit() async {
    final updated = await Navigator.of(context).push<Recipe>(
      MaterialPageRoute(builder: (_) => RecipeFormScreen(recipe: _recipe)),
    );
    if (updated == null || !mounted) return;
    setState(() => _recipe = updated);
  }

  Future<void> _delete() async {
    final title = _recipe.title;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus resep?'),
        content: Text('$title akan dihapus dan tidak bisa dikembalikan.'),
        actions: [
          TextButton(
            key: const Key('recipe-delete-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            key: const Key('recipe-delete-confirm'),
            style: TextButton.styleFrom(
              foregroundColor: PnPalette.of(context).blood,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final service = RecipeAlchemistService(context.read<ApiClient>());
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    try {
      await service.deleteRecipe(_recipe.id);
      _showMessage('$title dihapus.');
      navigator.pop();
    } catch (error) {
      _showMessage(recipeAlchemistErrorText(error));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final recipe = _recipe;
    final time = recipe.cookTimeLabel;
    final diet = recipe.dietLabel;
    final steps = recipe.instructionSteps;

    return PnScaffold(
      activeModule: 2,
      body: PnPageList(
        children: [
          Row(
            children: [
              Expanded(child: Text('Detail resep', style: PnType.label(context, color: palette.hex, size: 12))),
              if (recipe.isOwner) ...[
                Tooltip(
                  message: 'Ubah resep',
                  child: OutlinedButton(
                    key: const Key('recipe-detail-edit'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                    onPressed: _busy ? null : _edit,
                    child: const Text('Ubah'),
                  ),
                ),
                const SizedBox(width: 6),
                Tooltip(
                  message: 'Hapus resep',
                  child: TextButton(
                    key: const Key('recipe-detail-delete'),
                    style: TextButton.styleFrom(foregroundColor: palette.blood),
                    onPressed: _busy ? null : _delete,
                    child: const Text('Hapus'),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          if (recipe.hasImage)
            Center(child: RecipeThumbnail(url: recipe.imageUrl, size: 160))
          else
            Center(child: PnHalftone(illustration: 'recipe_alchemist', color: palette.hex, size: 140)),
          const SizedBox(height: 16),
          Text(
            recipe.title,
            key: const Key('recipe-detail-title'),
            style: PnType.heading(context, size: 32),
          ),
          if (recipe.username.isNotEmpty)
            Text(
              'oleh ${recipe.username}',
              style: AppTheme.mono(context).copyWith(color: palette.muted, fontSize: 12),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (time != null) RecipeTag(label: time, icon: Icons.timer_outlined),
              if (diet != null) RecipeTag(label: diet),
              if (recipe.isFromSpoonacular)
                RecipeTag(label: recipe.source.label, color: palette.frost),
              RecipeTag(
                label: recipe.isPublic ? 'Publik' : 'Pribadi',
                icon: recipe.isPublic ? Icons.public : Icons.lock_outline,
                color: palette.ecto,
              ),
            ],
          ),
          if (recipe.hasSourceUrl) ...[
            const SizedBox(height: 12),
            SelectableText(
              recipe.sourceUrl,
              key: const Key('recipe-detail-source'),
              style: theme.textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
          ],
          const SizedBox(height: 24),
          Text('Bahan', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final line in recipe.ingredientList)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•  ', style: TextStyle(color: palette.hex, fontWeight: FontWeight.w700)),
                  Expanded(child: Text(line, style: theme.textTheme.bodyMedium)),
                ],
              ),
            ),
          const SizedBox(height: 24),
          Text('Langkah memasak', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          if (steps.isEmpty)
            Text(
              recipe.isOwner
                  ? 'Belum ada langkah memasak. Ketuk ikon ubah untuk menambahkannya.'
                  : 'Belum ada langkah memasak.',
              key: const Key('recipe-detail-no-steps'),
              style: theme.textTheme.bodyMedium?.copyWith(color: palette.muted),
            )
          else
            for (var i = 0; i < steps.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 30,
                      child: Text('${i + 1}.', style: theme.textTheme.titleLarge?.copyWith(color: palette.hex, fontSize: 18)),
                    ),
                    Expanded(
                      child: Text(steps[i], style: theme.textTheme.bodyMedium),
                    ),
                  ],
                ),
              ),
          if (recipe.isOwner && recipe.notes.isNotEmpty) ...[
            const SizedBox(height: 24),
            Card(
              key: const Key('recipe-detail-notes'),
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.lock_outline, size: 16, color: palette.muted),
                        const SizedBox(width: 6),
                        Text(
                          'Catatan pribadi',
                          style: theme.textTheme.titleSmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(recipe.notes, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
