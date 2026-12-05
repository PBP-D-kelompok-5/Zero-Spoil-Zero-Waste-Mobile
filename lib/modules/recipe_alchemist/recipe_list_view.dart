import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import 'models/recipe.dart';
import 'models/recipe_choices.dart';
import 'recipe_alchemist_service.dart';
import 'recipe_detail_screen.dart';
import 'recipe_form_screen.dart';
import 'widgets/recipe_card.dart';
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
    final list = RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<Recipe>>(
        future: _recipes,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return RecipeMessageList(
              icon: Icons.cloud_off,
              message: recipeAlchemistErrorText(snapshot.error!),
              action: OutlinedButton(
                key: const Key('recipe-retry'),
                onPressed: _refresh,
                child: const Text('Coba lagi'),
              ),
            );
          }
          final recipes = snapshot.data ?? const <Recipe>[];
          if (recipes.isEmpty) {
            return RecipeMessageList(
              icon: Icons.menu_book_outlined,
              message: _isMine
                  ? 'Koleksimu masih kosong. Tulis resepmu sendiri, atau simpan resep dari tab Cari.'
                  : 'Belum ada resep yang dibagikan ke komunitas.',
            );
          }
          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            // Ruang bawah supaya kartu terakhir tidak tertutup tombol tulis.
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: recipes.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) => RecipeCard(
              key: Key('recipe-card-${recipes[index].id}'),
              recipe: recipes[index],
              showAuthor: !_isMine,
              onTap: () => _openDetail(recipes[index]),
            ),
          );
        },
      ),
    );

    if (!_isMine) return list;
    return Stack(
      children: [
        Positioned.fill(child: list),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            key: const Key('recipe-add'),
            heroTag: null,
            onPressed: _openForm,
            icon: const Icon(Icons.add),
            label: const Text('Tulis resep'),
          ),
        ),
      ],
    );
  }
}
