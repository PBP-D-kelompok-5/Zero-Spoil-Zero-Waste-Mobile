/// Pilihan tetap modul Recipe Alchemist. Nilainya sama dengan `forms.py` dan `models.py`
/// di repo Django, jadi kode yang dikirim ke API selalu diterima server.

/// Preferensi diet. [code] dikirim/diterima API (mis. `?diet=gluten free`); sama dengan
/// `DIETS` di `recipe_alchemist/forms.py` dan dengan daftar `diets` dari Spoonacular.
enum RecipeDiet {
  vegetarian('vegetarian', 'Vegetarian'),
  vegan('vegan', 'Vegan'),
  glutenFree('gluten free', 'Bebas gluten'),
  dairyFree('dairy free', 'Bebas susu');

  const RecipeDiet(this.code, this.label);

  final String code;
  final String label;

  /// null untuk string kosong ("tidak ada diet") atau kode yang tidak dikenal.
  static RecipeDiet? fromCode(String? code) {
    for (final diet in values) {
      if (diet.code == code) return diet;
    }
    return null;
  }
}

/// Asal resep (`Recipe.Source` di Django). Resep Spoonacular yang disimpan berfungsi
/// sebagai bookmark yang tetap bisa diubah.
enum RecipeSource {
  custom('CUSTOM', 'Resep kustom'),
  spoonacular('SPOONACULAR', 'Spoonacular');

  const RecipeSource(this.code, this.label);

  final String code;
  final String label;

  static RecipeSource fromCode(String? code) => values.firstWhere(
    (source) => source.code == code,
    orElse: () => RecipeSource.custom,
  );
}

/// Cakupan daftar resep: nilai `?scope=` di `GET /api/recipes/`.
enum RecipeScope {
  mine('mine', 'Koleksi Saya', requiresLogin: true),
  community('community', 'Komunitas', requiresLogin: false);

  const RecipeScope(this.code, this.label, {required this.requiresLogin});

  final String code;
  final String label;

  /// Koleksi pribadi butuh login; resep komunitas boleh dibaca tamu.
  final bool requiresLogin;
}