import 'recipe_choices.dart';

/// Satu resep, dari `GET /api/recipes/` atau `GET /api/recipes/<id>/`.
/// Field mengikuti `RecipeSerializer` di Django (bukan `Recipe.to_dict()` yang dipakai
/// `/recipes/json/`): perhatikan `username`, bukan `author`, dan `ingredients` berupa
/// teks sedangkan daftar per baris ada di `ingredient_list`.
class Recipe {
  const Recipe({
    required this.id,
    required this.title,
    required this.username,
    required this.source,
    this.spoonacularId,
    this.sourceUrl = '',
    this.imageUrl = '',
    required this.ingredients,
    required this.ingredientList,
    this.instructions = '',
    this.cookTimeMinutes,
    this.diet,
    this.notes = '',
    required this.isPublic,
    required this.isOwner,
    this.createdAt,
    this.updatedAt,
    this.matched = const [],
  });

  factory Recipe.fromJson(Map<String, dynamic> json) {
    final ingredients = json['ingredients'] as String? ?? '';
    return Recipe(
      id: json['id'] as int,
      title: json['title'] as String,
      username: json['username'] as String? ?? '',
      source: RecipeSource.fromCode(json['source'] as String?),
      spoonacularId: json['spoonacular_id'] as int?,
      sourceUrl: json['source_url'] as String? ?? '',
      imageUrl: json['image_url'] as String? ?? '',
      ingredients: ingredients,
      // Cadangan bila server tidak mengirim `ingredient_list`.
      ingredientList: json['ingredient_list'] is List
          ? _strings(json['ingredient_list'])
          : splitLines(ingredients),
      instructions: json['instructions'] as String? ?? '',
      cookTimeMinutes: json['cook_time_minutes'] as int?,
      diet: RecipeDiet.fromCode(json['diet'] as String?),
      // Server menghapus `notes` dari resep milik orang lain.
      notes: json['notes'] as String? ?? '',
      isPublic: json['is_public'] as bool? ?? false,
      isOwner: json['is_owner'] as bool? ?? false,
      createdAt: _parseDateTime(json['created_at']),
      updatedAt: _parseDateTime(json['updated_at']),
      matched: _strings(json['matched']),
    );
  }

  /// Membaca respons daftar (`GET /api/recipes/`: list JSON tanpa pagination).
  static List<Recipe> listFromJson(dynamic data) {
    if (data is! List) {
      throw const FormatException('Expected a list of recipes.');
    }
    return data.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException(
          'Expected each recipe to be a JSON object.',
        );
      }
      return Recipe.fromJson(item);
    }).toList();
  }

  /// Memecah teks per baris menjadi daftar tanpa baris kosong.
  /// Dipakai juga oleh `RecipeDraft` untuk merapikan bahan sebelum dikirim.
  static List<String> splitLines(String text) => text
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();

  static List<String> _strings(Object? value) =>
      value is List ? value.map((item) => '$item').toList() : const [];

  static DateTime? _parseDateTime(Object? value) =>
      value is String ? DateTime.parse(value) : null;

  final int id;
  final String title;

  /// Pemilik resep.
  final String username;
  final RecipeSource source;

  /// ID resep di Spoonacular; null untuk resep kustom.
  final int? spoonacularId;

  /// Tautan resep asli (kosong untuk resep kustom).
  final String sourceUrl;

  /// Foto dari Spoonacular (kosong bila tidak ada).
  final String imageUrl;

  /// Bahan sebagai teks, satu bahan per baris. Dipakai sebagai isi awal form ubah.
  final String ingredients;

  /// Bahan per baris, siap ditampilkan sebagai daftar.
  final List<String> ingredientList;
  final String instructions;
  final int? cookTimeMinutes;
  final RecipeDiet? diet;

  /// Catatan pribadi. Kosong untuk resep milik orang lain (server tidak mengirimnya).
  final String notes;
  final bool isPublic;

  /// True bila resep ini milik pengguna yang sedang login. Tombol ubah/hapus
  /// dan catatan pribadi hanya ditampilkan bila true.
  final bool isOwner;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Bahan yang cocok dengan pencarian. Hanya terisi di `local_results` hasil
  /// pencarian; kosong di daftar dan detail biasa.
  final List<String> matched;

  bool get isFromSpoonacular => source == RecipeSource.spoonacular;
  bool get hasImage => imageUrl.isNotEmpty;
  bool get hasSourceUrl => sourceUrl.isNotEmpty;
  String? get dietLabel => diet?.label;

  /// Langkah memasak per baris, tanpa baris kosong.
  List<String> get instructionSteps => splitLines(instructions);

  /// Contoh: "15 menit", "1 jam", "1 jam 15 menit". Null bila waktu tidak diisi.
  String? get cookTimeLabel => formatCookTime(cookTimeMinutes);
}

/// Format waktu masak untuk kartu dan detail resep.
String? formatCookTime(int? minutes) {
  if (minutes == null || minutes < 1) return null;
  if (minutes < 60) return '$minutes menit';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0 ? '$hours jam' : '$hours jam $rest menit';
}
