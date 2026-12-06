import '../../core/api_client.dart';
import 'models/recipe.dart';
import 'models/recipe_choices.dart';
import 'models/recipe_draft.dart';
import 'models/recipe_search.dart';

/// Pemanggilan web service Recipe Alchemist (`/api/recipes/`, lihat docs/API_MOBILE.md
/// di repo Django). Halaman cukup memanggil service ini; urusan HTTP, session, CSRF,
/// dan error ada di [ApiClient].
class RecipeAlchemistService {
  const RecipeAlchemistService(this._api);

  final ApiClient _api;

  static const _base = '/api/recipes';

  /// Daftar resep. [RecipeScope.mine] butuh login (tamu mendapat 401/403),
  /// [RecipeScope.community] boleh dibaca tamu.
  Future<List<Recipe>> fetchRecipes(RecipeScope scope) async {
    final data = await _api.get('$_base/', query: {'scope': scope.code});
    return Recipe.listFromJson(data);
  }

  Future<Recipe> fetchRecipe(int id) async =>
      _recipe(await _api.get('$_base/$id/'));

  Future<Recipe> createRecipe(RecipeDraft draft) async =>
      _recipe(await _api.post('$_base/', draft.toJson()));

  Future<Recipe> updateRecipe(int id, RecipeDraft draft) async =>
      _recipe(await _api.put('$_base/$id/', draft.toJson()));

  Future<void> deleteRecipe(int id) async {
    await _api.delete('$_base/$id/');
  }

  /// Cari resep dari bahan lewat Spoonacular, ditambah resep lokal yang cocok.
  /// Kegagalan Spoonacular (kuota habis, tanpa API key) tidak dilempar: pesannya ada
  /// di [RecipeSearchResult.error] dan `localResults` tetap terisi.
  Future<RecipeSearchResult> search(RecipeSearchFilters filters) async {
    final data = await _api.get('$_base/search/', query: filters.toQuery());
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Expected a search result object.');
    }
    return RecipeSearchResult.fromJson(data);
  }

  /// Simpan resep Spoonacular ke koleksi pengguna. Butuh login: tamu mendapat
  /// 403 dari DRF (bukan 401), keduanya tercakup oleh `ApiException.isUnauthorized`.
  Future<Recipe> saveFromSpoonacular(SpoonacularRecipe recipe) async =>
      _recipe(await _api.post('$_base/save/', recipe.toSaveJson()));

  static Recipe _recipe(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Expected a recipe object.');
    }
    return Recipe.fromJson(data);
  }
}

/// Pesan error untuk SnackBar di halaman Recipe Alchemist.
String recipeAlchemistErrorText(Object error) {
  if (error is ApiException) {
    // Pesan 429 bawaan DRF masih bercampur bahasa Inggris.
    if (error.statusCode == 429) {
      return 'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.';
    }
    return error.message;
  }
  return 'Terjadi kesalahan. Coba lagi.';
}
