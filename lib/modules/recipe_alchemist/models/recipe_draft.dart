import 'recipe.dart';
import 'recipe_choices.dart';

/// Isi form tulis/ubah resep. Dikirim sebagai body `POST /api/recipes/` atau
/// `PUT /api/recipes/<id>/`. Field mengikuti `RecipeForm` di Django.
class RecipeDraft {
  RecipeDraft({
    this.title = '',
    this.ingredients = '',
    this.instructions = '',
    this.cookTimeMinutes,
    this.diet,
    this.notes = '',
    this.isPublic = false,
  });

  /// Isi awal form ubah. Berlaku juga untuk resep yang disimpan dari Spoonacular.
  factory RecipeDraft.fromRecipe(Recipe recipe) => RecipeDraft(
    title: recipe.title,
    ingredients: recipe.ingredients,
    instructions: recipe.instructions,
    cookTimeMinutes: recipe.cookTimeMinutes,
    diet: recipe.diet,
    notes: recipe.notes,
    isPublic: recipe.isPublic,
  );

  /// Batas waktu masak di server (`MinValueValidator` dan `MaxValueValidator`).
  static const minCookMinutes = 1;
  static const maxCookMinutes = 1440;

  String title;

  /// Satu bahan per baris, mis. "2 butir telur".
  String ingredients;
  String instructions;

  /// null = tidak diisi.
  int? cookTimeMinutes;

  /// null = tidak ada preferensi diet.
  RecipeDiet? diet;

  /// Catatan pribadi, hanya terlihat oleh pemilik.
  String notes;

  /// True = dibagikan ke komunitas.
  bool isPublic;

  Map<String, dynamic> toJson() => {
    'title': title.trim(),
    'ingredients': Recipe.splitLines(ingredients).join('\n'),
    'instructions': instructions.trim(),
    'cook_time_minutes': cookTimeMinutes,
    'diet': diet?.code ?? '',
    'notes': notes.trim(),
    'is_public': isPublic,
  };
}
