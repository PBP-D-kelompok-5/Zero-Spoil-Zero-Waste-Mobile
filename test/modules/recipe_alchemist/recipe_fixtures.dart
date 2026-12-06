import 'dart:convert';

/// JSON contoh seperti yang dikirim `RecipeSerializer` di Django, untuk tes model.
///
/// - id 1: resep kustom pribadi milik pengguna yang login (ada `notes`).
/// - id 2: resep Spoonacular milik orang lain (tanpa `notes`, bukan pemilik).
/// - id 3: resep publik kustom milik sendiri tanpa waktu, diet, dan langkah.
const recipesJson = r'''
[
  {
    "id": 1,
    "title": "Nasi Goreng Sisa Sayur",
    "username": "alice",
    "source": "CUSTOM",
    "spoonacular_id": null,
    "source_url": "",
    "image_url": "",
    "ingredients": "2 butir telur\nnasi\nbayam",
    "ingredient_list": ["2 butir telur", "nasi", "bayam"],
    "instructions": "Tumis bawang.\n\nMasukkan nasi dan bayam.\nAngkat.",
    "cook_time_minutes": 15,
    "diet": "vegetarian",
    "notes": "Pakai kecap manis",
    "is_public": false,
    "is_owner": true,
    "created_at": "2026-11-20T08:15:30.123456+07:00",
    "updated_at": "2026-11-21T19:05:00+07:00"
  },
  {
    "id": 2,
    "title": "Egg Fried Rice",
    "username": "bob",
    "source": "SPOONACULAR",
    "spoonacular_id": 716429,
    "source_url": "https://example.com/egg-fried-rice",
    "image_url": "https://img.example.com/716429.jpg",
    "ingredients": "eggs\nrice\nsoy sauce",
    "ingredient_list": ["eggs", "rice", "soy sauce"],
    "instructions": "Fry it.",
    "cook_time_minutes": 75,
    "diet": "gluten free",
    "is_public": true,
    "is_owner": false,
    "created_at": "2026-11-18T10:00:00Z",
    "updated_at": "2026-11-18T10:00:00Z"
  },
  {
    "id": 3,
    "title": "Tumis Kangkung",
    "username": "alice",
    "source": "CUSTOM",
    "spoonacular_id": null,
    "source_url": "",
    "image_url": "",
    "ingredients": "kangkung\nbawang putih",
    "ingredient_list": ["kangkung", "bawang putih"],
    "instructions": "",
    "cook_time_minutes": null,
    "diet": "",
    "notes": "",
    "is_public": true,
    "is_owner": true,
    "created_at": "2026-11-19T09:00:00+07:00",
    "updated_at": "2026-11-19T09:00:00+07:00"
  }
]
''';

/// Satu objek resep dari [recipesJson], dengan field yang bisa diganti per tes.
Map<String, dynamic> recipeJson([Map<String, dynamic> overrides = const {}]) {
  final recipes = jsonDecode(recipesJson) as List;
  return {...(recipes.first as Map<String, dynamic>), ...overrides};
}

/// Respons `GET /api/recipes/search/`: satu hasil Spoonacular, satu resep lokal yang cocok,
/// dan satu resep yang sudah tersimpan.
const searchJson = r'''
{
  "results": [
    {
      "id": 716429,
      "title": "Egg Fried Rice",
      "image": "https://img.example.com/716429.jpg",
      "used": ["egg", "rice"],
      "missed": ["soy sauce"],
      "ingredients": ["egg", "rice", "soy sauce"],
      "minutes": 25,
      "diets": ["gluten free", "lacto ovo vegetarian"],
      "source_url": "https://example.com/egg-fried-rice"
    },
    {
      "id": 99,
      "title": "Plain Rice",
      "image": "",
      "used": ["rice"],
      "missed": [],
      "minutes": null,
      "diets": [],
      "source_url": ""
    }
  ],
  "local_results": [
    {
      "id": 1,
      "title": "Nasi Goreng Sisa Sayur",
      "username": "alice",
      "source": "CUSTOM",
      "spoonacular_id": null,
      "source_url": "",
      "image_url": "",
      "ingredients": "2 butir telur\nnasi",
      "ingredient_list": ["2 butir telur", "nasi"],
      "instructions": "",
      "cook_time_minutes": 15,
      "diet": "",
      "notes": "",
      "is_public": true,
      "is_owner": true,
      "created_at": "2026-11-20T08:15:30+07:00",
      "updated_at": "2026-11-20T08:15:30+07:00",
      "matched": ["telur", "nasi"]
    }
  ],
  "error": null,
  "saved_ids": [716429]
}
''';
