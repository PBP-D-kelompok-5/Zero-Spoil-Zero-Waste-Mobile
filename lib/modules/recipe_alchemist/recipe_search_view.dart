import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../theme/app_theme.dart';
import 'models/recipe.dart';
import 'models/recipe_choices.dart';
import 'models/recipe_search.dart';
import 'recipe_alchemist_service.dart';
import 'recipe_detail_screen.dart';
import 'widgets/login_prompt.dart';
import 'widgets/recipe_card.dart';
import 'widgets/spoonacular_recipe_card.dart';

/// Tab Cari: form bahan + filter, lalu hasil Spoonacular dan resep lokal.
///
/// Boleh dipakai tamu. Bahan dari Death Clock hanya ikut dicari bila sudah login, dan
/// menyimpan resep Spoonacular butuh login (tamu diarahkan ke halaman masuk).
class RecipeSearchView extends StatefulWidget {
  const RecipeSearchView({super.key});

  @override
  State<RecipeSearchView> createState() => _RecipeSearchViewState();
}

class _RecipeSearchViewState extends State<RecipeSearchView>
    with AutomaticKeepAliveClientMixin {
  /// Pilihan waktu masak maksimum (menit); semuanya di dalam batas server (5-240).
  static const _timeChoices = [15, 30, 45, 60, 120];

  final _ingredients = TextEditingController();
  bool _usePantry = true;
  int? _maxMinutes;
  RecipeDiet? _diet;

  bool _loading = false;
  String? _hint;
  String? _failure;
  RecipeSearchResult? _result;

  /// `spoonacular_id` yang sudah tersimpan; bertambah saat pengguna menyimpan.
  Set<int> _saved = {};
  final _saving = <int>{};

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _ingredients.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    FocusScope.of(context).unfocus();
    final api = context.read<ApiClient>();
    final filters = RecipeSearchFilters(
      ingredients: _ingredients.text,
      usePantry: api.isLoggedIn && _usePantry,
      maxMinutes: _maxMinutes,
      diet: _diet,
    );
    if (!filters.hasIngredients && !filters.usePantry) {
      setState(() {
        _hint = api.isLoggedIn
            ? 'Isi bahan dulu, atau aktifkan bahan dari Death Clock.'
            : 'Isi bahan dulu, mis. "telur, nasi, bayam".';
      });
      return;
    }

    setState(() {
      _hint = null;
      _failure = null;
      _loading = true;
    });
    try {
      final result = await RecipeAlchemistService(api).search(filters);
      if (!mounted) return;
      setState(() {
        _result = result;
        _saved = {...result.savedIds};
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _result = null;
        _failure = recipeAlchemistErrorText(error);
        _loading = false;
      });
    }
  }

  Future<void> _save(SpoonacularRecipe recipe) async {
    const loginMessage = 'Masuk dulu untuk menyimpan resep ke koleksimu.';
    final api = context.read<ApiClient>();
    if (!api.isLoggedIn) {
      await promptLogin(context, loginMessage);
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving.add(recipe.id));
    try {
      await RecipeAlchemistService(api).saveFromSpoonacular(recipe);
      if (!mounted) return;
      setState(() => _saved.add(recipe.id));
      messenger.showSnackBar(
        SnackBar(content: Text('${recipe.title} disimpan ke Koleksi Saya.')),
      );
    } catch (error) {
      if (!mounted) return;
      if (error is ApiException && error.isUnauthorized) {
        // Sesi habis: minta masuk lagi alih-alih menampilkan error mentah.
        await promptLogin(context, loginMessage);
      } else {
        messenger.showSnackBar(
          SnackBar(content: Text(recipeAlchemistErrorText(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving.remove(recipe.id));
    }
  }

  Future<void> _openDetail(Recipe recipe) => Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipe: recipe)),
  );

  @override
  Widget build(BuildContext context) {
    super.build(context); // wajib untuk AutomaticKeepAliveClientMixin
    final loggedIn = context.select<ApiClient, bool>((api) => api.isLoggedIn);
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  key: const Key('recipe-search-ingredients'),
                  controller: _ingredients,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  decoration: const InputDecoration(
                    labelText: 'Bahan tambahan',
                    hintText: 'telur, nasi, bayam',
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int?>(
                        key: const Key('recipe-search-time'),
                        initialValue: _maxMinutes,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Maks. waktu masak'),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('Bebas'),
                          ),
                          for (final minutes in _timeChoices)
                            DropdownMenuItem<int?>(
                              value: minutes,
                              child: Text('≤ ${formatCookTime(minutes)}'),
                            ),
                        ],
                        onChanged: (value) => setState(() => _maxMinutes = value),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<RecipeDiet?>(
                        key: const Key('recipe-search-diet'),
                        initialValue: _diet,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Preferensi diet'),
                        items: [
                          const DropdownMenuItem<RecipeDiet?>(
                            value: null,
                            child: Text('Semua diet'),
                          ),
                          for (final diet in RecipeDiet.values)
                            DropdownMenuItem<RecipeDiet?>(
                              value: diet,
                              child: Text(diet.label, overflow: TextOverflow.ellipsis),
                            ),
                        ],
                        onChanged: (value) => setState(() => _diet = value),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                FilledButton(
                  key: const Key('recipe-search-submit'),
                  onPressed: _loading ? null : _search,
                  child: Text(_loading ? 'Mencari…' : 'Cari resep'),
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  key: const Key('recipe-search-pantry'),
                  contentPadding: EdgeInsets.zero,
                  title: Text('Pakai bahan dari Death Clock', style: theme.textTheme.bodyMedium),
                  subtitle: loggedIn
                      ? null
                      : Text(
                          'Masuk untuk memakai inventarismu.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.muted,
                          ),
                        ),
                  value: loggedIn && _usePantry,
                  onChanged: loggedIn ? (value) => setState(() => _usePantry = value) : null,
                ),
              ],
            ),
          ),
        ),
        if (_hint case final hint?) ...[
          const SizedBox(height: 12),
          Text(
            hint,
            key: const Key('recipe-search-hint'),
            style: theme.textTheme.bodyMedium?.copyWith(color: palette.ember),
          ),
        ],
        const SizedBox(height: 16),
        ..._buildOutcome(context),
      ],
    );
  }

  List<Widget> _buildOutcome(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);

    if (_loading) {
      return const [Center(child: CircularProgressIndicator())];
    }
    if (_failure case final failure?) {
      return [
        _Banner(
          key: const Key('recipe-search-failure'),
          icon: Icons.cloud_off,
          message: failure,
          color: palette.blood,
        ),
      ];
    }
    final result = _result;
    if (result == null) return const [];

    return [
      if (result.error case final error?)
        _Banner(
          key: const Key('recipe-search-error'),
          icon: Icons.warning_amber_rounded,
          message: error,
          color: palette.ember,
        ),
      if (result.isEmpty && result.error == null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text(
            'Belum ada resep yang cocok. Coba tambah bahan atau longgarkan filter.',
            key: const Key('recipe-search-empty'),
            style: theme.textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ),
      if (result.results.isNotEmpty) ...[
        _SectionTitle('Dari Spoonacular · ${result.results.length}'),
        for (final recipe in result.results) ...[
          SpoonacularRecipeCard(
            key: Key('recipe-result-${recipe.id}'),
            recipe: recipe,
            saved: _saved.contains(recipe.id),
            saving: _saving.contains(recipe.id),
            onSave: () => _save(recipe),
          ),
          const SizedBox(height: 12),
        ],
      ],
      if (result.localResults.isNotEmpty) ...[
        _SectionTitle('Di koleksi dan komunitas · ${result.localResults.length}'),
        for (final recipe in result.localResults) ...[
          RecipeCard(
            key: Key('recipe-local-${recipe.id}'),
            recipe: recipe,
            onTap: () => _openDetail(recipe),
          ),
          const SizedBox(height: 12),
        ],
      ],
    ];
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 12),
    child: Text(text, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 19)),
  );
}

class _Banner extends StatelessWidget {
  const _Banner({
    super.key,
    required this.icon,
    required this.message,
    required this.color,
  });

  final IconData icon;
  final String message;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: PnPalette.of(context).card,
        border: Border(
          left: BorderSide(color: color, width: 6),
          top: BorderSide(color: color, width: 1.5),
          right: BorderSide(color: color, width: 1.5),
          bottom: BorderSide(color: color, width: 1.5),
        ),
        borderRadius: BorderRadius.circular(4),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.55), offset: const Offset(3, 3))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
