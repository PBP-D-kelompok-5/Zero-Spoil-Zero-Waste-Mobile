import 'recipe.dart';
import 'recipe_choices.dart';

/// Filter pencarian resep, dikirim sebagai query `GET /api/recipes/search/`.
/// Batas angkanya sama dengan `SearchForm` di Django.
class RecipeSearchFilters {
  const RecipeSearchFilters({
    this.ingredients = '',
    this.usePantry = true,
    this.maxMinutes,
    this.diet,
  });

  static const minMinutes = 5;
  static const maxAllowedMinutes = 240;

  /// Bahan tambahan, dipisah koma, mis. "telur, nasi, bayam".
  final String ingredients;

  /// Ikutkan bahan aktif dari Death Clock (hanya berlaku bila sudah login).
  final bool usePantry;

  /// Waktu masak maksimum (menit), null = bebas.
  final int? maxMinutes;
  final RecipeDiet? diet;

  /// Pencarian kosong tidak ada gunanya: tanpa bahan ketikan dan tanpa bahan pantry.
  bool get hasIngredients => ingredients.trim().isNotEmpty;

  /// Parameter query. Nilai null atau kosong dibuang oleh `ApiClient.uri`.
  Map<String, dynamic> toQuery() => {
    'ingredients': ingredients.trim(),
    'use_pantry': usePantry ? '1' : null,
    'max_minutes': maxMinutes,
    'diet': diet?.code,
  };
}

/// Satu resep dari Spoonacular (belum disimpan). Bentuknya sama dengan hasil
/// `find_by_ingredients()` di `recipe_alchemist/services.py`.
class SpoonacularRecipe {
  const SpoonacularRecipe({
    required this.id,
    required this.title,
    this.image = '',
    this.used = const [],
    this.missed = const [],
    required this.ingredients,
    this.minutes,
    this.diets = const [],
    this.sourceUrl = '',
  });

  factory SpoonacularRecipe.fromJson(Map<String, dynamic> json) {
    final used = _strings(json['used']);
    final missed = _strings(json['missed']);
    return SpoonacularRecipe(
      id: json['id'] as int,
      title: json['title'] as String,
      image: json['image'] as String? ?? '',
      used: used,
      missed: missed,
      ingredients: json['ingredients'] is List
          ? _strings(json['ingredients'])
          : [...used, ...missed],
      minutes: (json['minutes'] as num?)?.toInt(),
      diets: _strings(json['diets']),
      sourceUrl: json['source_url'] as String? ?? '',
    );
  }

  static List<String> _strings(Object? value) =>
      value is List ? value.map((item) => '$item').toList() : const [];

  final int id;
  final String title;
  final String image;

  /// Bahan yang kamu punya dan dipakai resep ini.
  final List<String> used;

  /// Bahan yang masih kurang.
  final List<String> missed;

  /// Semua bahan (dipakai + kurang), dalam bahasa Inggris dari Spoonacular.
  final List<String> ingredients;
  final int? minutes;
  final List<String> diets;
  final String sourceUrl;

  bool get hasImage => image.isNotEmpty;
  String? get cookTimeLabel => formatCookTime(minutes);

  /// Diet yang dikenal aplikasi, untuk ditampilkan sebagai label.
  List<RecipeDiet> get knownDiets =>
      diets.map(RecipeDiet.fromCode).whereType<RecipeDiet>().toList();

  /// Body `POST /api/recipes/save/`. Waktu di luar 1-1440 menit dikirim sebagai null
  /// supaya tidak ditolak validasi server.
  Map<String, dynamic> toSaveJson() {
    final time = minutes;
    final validTime = time != null && time >= 1 && time <= 1440;
    return {
      'spoonacular_id': id,
      'title': title,
      'source_url': sourceUrl,
      'image_url': image,
      'ingredients': ingredients,
      'cook_time_minutes': validTime ? time : null,
    };
  }
}

/// Respons `GET /api/recipes/search/`: resep Spoonacular dan resep lokal (koleksi sendiri
/// + komunitas) yang cocok. Bila Spoonacular gagal (kuota habis, tanpa API key), [error]
/// berisi pesannya dan [localResults] tetap terisi, seperti di situs web.
class RecipeSearchResult {
  const RecipeSearchResult({
    this.results = const [],
    this.localResults = const [],
    this.error,
    this.savedIds = const {},
  });

  factory RecipeSearchResult.fromJson(Map<String, dynamic> json) {
    final error = json['error'];
    return RecipeSearchResult(
      results: _list(json['results'], SpoonacularRecipe.fromJson),
      localResults: _list(json['local_results'], Recipe.fromJson),
      error: error is String && error.isNotEmpty ? error : null,
      savedIds: json['saved_ids'] is List
          ? (json['saved_ids'] as List).map((id) => id as int).toSet()
          : const {},
    );
  }

  static List<T> _list<T>(
    Object? data,
    T Function(Map<String, dynamic>) parse,
  ) => data is List
      ? data.map((item) => parse(item as Map<String, dynamic>)).toList()
      : <T>[];

  final List<SpoonacularRecipe> results;
  final List<Recipe> localResults;
  final String? error;

  /// `spoonacular_id` yang sudah ada di koleksi pengguna (tombol "Tersimpan").
  final Set<int> savedIds;

  bool get isEmpty => results.isEmpty && localResults.isEmpty;
  bool isSaved(SpoonacularRecipe recipe) => savedIds.contains(recipe.id);
}
