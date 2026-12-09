import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import 'models/recipe.dart';
import 'models/recipe_choices.dart';
import 'recipe_alchemist_service.dart';
import 'recipe_detail_screen.dart';
import 'recipe_form_screen.dart';
import 'widgets/recipe_card.dart';
import '../../widgets/pn/pn_page.dart';
import 'widgets/recipe_message_list.dart';

/// Daftar resep untuk satu [RecipeScope] (`GET /api/recipes/?scope=...`).
/// Di Koleksi Saya ada tombol "Tulis resep" yang membuka form.
class RecipeListView extends StatefulWidget {
  const RecipeListView({super.key, required this.scope});

  final RecipeScope scope;

  @override
  State<RecipeListView> createState() => _RecipeListViewState();
}

class _RecipeListViewState extends State<RecipeListView> {
  late Future<List<Recipe>> _recipes;

  bool get _isMine => widget.scope == RecipeScope.mine;

  RecipeAlchemistService get _service =>
      RecipeAlchemistService(context.read<ApiClient>());

  @override
  void initState() {
    super.initState();
    _recipes = _service.fetchRecipes(widget.scope);
  }

  /// Muat ulang daftar, mis. setelah menulis, mengubah, atau menghapus resep.
  Future<void> _refresh() async {
    final recipes = _service.fetchRecipes(widget.scope);
    setState(() {
      _recipes = recipes;
    });
    try {
      await recipes;
    } on ApiException {
      // Pesan error ditampilkan oleh FutureBuilder.
    }
  }

  Future<void> _openForm() async {
    final created = await Navigator.of(context).push<Recipe>(
      MaterialPageRoute(builder: (_) => const RecipeFormScreen()),
    );
    if (created != null && mounted) await _refresh();
  }

  Future<void> _openDetail(Recipe recipe) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipe: recipe)),
    );
    // Detail bisa mengubah atau menghapus resep.
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<Recipe>>(
        future: _recipes,
        builder: (context, snapshot) {
          final content = <Widget>[];
          if (snapshot.connectionState != ConnectionState.done) {
            content.add(const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ));
          } else if (snapshot.hasError) {
            content.add(RecipeMessageCard(
              message: recipeAlchemistErrorText(snapshot.error!),
              action: OutlinedButton(
                key: const Key('recipe-retry'),
                onPressed: _refresh,
                child: const Text('Coba lagi'),
              ),
            ));
          } else {
            final recipes = snapshot.data ?? const <Recipe>[];
            if (recipes.isEmpty) {
              content.add(RecipeMessageCard(
                message: _isMine
                    ? 'Koleksimu masih kosong. Simpan hasil pencarian atau tulis resepmu sendiri.'
                    : 'Belum ada resep yang dibagikan ke komunitas.',
              ));
            } else {
              for (final recipe in recipes) {
                content
                  ..add(RecipeCard(
                    key: Key('recipe-card-${recipe.id}'),
                    recipe: recipe,
                    showAuthor: !_isMine,
                    onTap: () => _openDetail(recipe),
                  ))
                  ..add(const SizedBox(height: 16));
              }
            }
          }
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(
                      _isMine ? 'Koleksi resepku' : 'Resep dari komunitas',
                      style: PnType.heading(context, size: 28),
                    ),
                  ),
                  if (_isMine) ...[
                    const SizedBox(width: 12),
                    FilledButton(
                      key: const Key('recipe-add'),
                      onPressed: _openForm,
                      child: const Text('+ Resep baru'),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 20),
              ...content,
            ],
          );
        },
      ),
    );
  }
}
