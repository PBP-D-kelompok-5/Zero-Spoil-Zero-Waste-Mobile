import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/recipe_alchemist/models/recipe.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/recipe_alchemist/models/recipe_choices.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/recipe_alchemist/models/recipe_draft.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/recipe_alchemist/models/recipe_search.dart';

import 'recipe_fixtures.dart';

void main() {
  group('Recipe', () {
    test('listFromJson membaca JSON dari RecipeSerializer Django', () {
      final recipes = Recipe.listFromJson(jsonDecode(recipesJson));

      expect(recipes, hasLength(3));
      expect(recipes.map((recipe) => recipe.id), [1, 2, 3]);

      final nasiGoreng = recipes[0];
      expect(nasiGoreng.title, 'Nasi Goreng Sisa Sayur');
      expect(nasiGoreng.username, 'alice');
      expect(nasiGoreng.source, RecipeSource.custom);
      expect(nasiGoreng.isFromSpoonacular, isFalse);
      expect(nasiGoreng.spoonacularId, isNull);
      expect(nasiGoreng.ingredientList, ['2 butir telur', 'nasi', 'bayam']);
      expect(nasiGoreng.ingredients, '2 butir telur\nnasi\nbayam');
      expect(nasiGoreng.cookTimeMinutes, 15);
      expect(nasiGoreng.diet, RecipeDiet.vegetarian);
      expect(nasiGoreng.dietLabel, 'Vegetarian');
      expect(nasiGoreng.notes, 'Pakai kecap manis');
      expect(nasiGoreng.isPublic, isFalse);
      expect(nasiGoreng.isOwner, isTrue);
      expect(nasiGoreng.createdAt, isNotNull);
      expect(nasiGoreng.matched, isEmpty);

      final egg = recipes[1];
      expect(egg.source, RecipeSource.spoonacular);
      expect(egg.isFromSpoonacular, isTrue);
      expect(egg.spoonacularId, 716429);
      expect(egg.hasImage, isTrue);
      expect(egg.hasSourceUrl, isTrue);
      expect(egg.diet, RecipeDiet.glutenFree);
      expect(egg.isPublic, isTrue);
    });

    test('resep milik orang lain tidak membawa catatan pribadi', () {
      final egg = Recipe.listFromJson(jsonDecode(recipesJson))[1];

      expect(egg.isOwner, isFalse);
      expect(egg.notes, '');
    });

    test('field opsional yang kosong atau null dibaca sebagai nilai aman', () {
      final tumis = Recipe.listFromJson(jsonDecode(recipesJson))[2];

      expect(tumis.cookTimeMinutes, isNull);
      expect(tumis.cookTimeLabel, isNull);
      expect(tumis.diet, isNull);
      expect(tumis.dietLabel, isNull);
      expect(tumis.instructionSteps, isEmpty);
      expect(tumis.hasImage, isFalse);
      expect(tumis.hasSourceUrl, isFalse);
    });

    test('instructionSteps membuang baris kosong', () {
      final nasiGoreng = Recipe.fromJson(recipeJson());

      expect(nasiGoreng.instructionSteps, [
        'Tumis bawang.',
        'Masukkan nasi dan bayam.',
        'Angkat.',
      ]);
    });

    test(
      'ingredientList dibuat dari teks bahan bila server tidak mengirimnya',
      () {
        final json = recipeJson()..remove('ingredient_list');

        expect(Recipe.fromJson(json).ingredientList, [
          '2 butir telur',
          'nasi',
          'bayam',
        ]);
      },
    );

    test('cookTimeLabel memakai menit dan jam', () {
      String? label(int? minutes) =>
          Recipe.fromJson(recipeJson({'cook_time_minutes': minutes}))
              .cookTimeLabel;

      expect(label(15), '15 menit');
      expect(label(60), '1 jam');
      expect(label(75), '1 jam 15 menit');
      expect(label(null), isNull);
    });

    test(
      'kode diet dan asal yang tidak dikenal tidak membuat parsing gagal',
      () {
        final recipe = Recipe.fromJson(
          recipeJson({'diet': 'carnivore', 'source': 'LAIN'}),
        );

        expect(recipe.diet, isNull);
        expect(recipe.source, RecipeSource.custom);
      },
    );

    test('listFromJson menolak data yang bukan list', () {
      expect(() => Recipe.listFromJson({'detail': 'x'}), throwsFormatException);
      expect(() => Recipe.listFromJson([1, 2]), throwsFormatException);
    });
  });

  group('Pilihan tetap', () {
    test('RecipeDiet sama dengan DIETS di Django', () {
      expect(RecipeDiet.values.map((diet) => diet.code), [
        'vegetarian',
        'vegan',
        'gluten free',
        'dairy free',
      ]);
      expect(RecipeDiet.fromCode('dairy free'), RecipeDiet.dairyFree);
      expect(RecipeDiet.dairyFree.label, 'Bebas susu');
      expect(RecipeDiet.fromCode(''), isNull);
      expect(RecipeDiet.fromCode(null), isNull);
    });

    test('RecipeScope: hanya Koleksi Saya yang butuh login', () {
      expect(RecipeScope.mine.code, 'mine');
      expect(RecipeScope.mine.requiresLogin, isTrue);
      expect(RecipeScope.community.code, 'community');
      expect(RecipeScope.community.requiresLogin, isFalse);
    });
  });

  group('RecipeDraft', () {
    test('toJson merapikan teks dan mengirim field sesuai RecipeForm', () {
      final draft = RecipeDraft(
        title: '  Telur Dadar  ',
        ingredients: ' 2 butir telur \r\n\n garam\n',
        instructions: '  Kocok lalu goreng.  ',
        cookTimeMinutes: 10,
        diet: RecipeDiet.vegetarian,
        notes: ' tambah daun bawang ',
        isPublic: true,
      );

      expect(draft.toJson(), {
        'title': 'Telur Dadar',
        'ingredients': '2 butir telur\ngaram',
        'instructions': 'Kocok lalu goreng.',
        'cook_time_minutes': 10,
        'diet': 'vegetarian',
        'notes': 'tambah daun bawang',
        'is_public': true,
      });
    });

    test('tanpa diet dan waktu, dikirim kosong dan null', () {
      final json = RecipeDraft(title: 'A', ingredients: 'x').toJson();

      expect(json['diet'], '');
      expect(json['cook_time_minutes'], isNull);
      expect(json['is_public'], isFalse);
    });

    test('fromRecipe mengisi form ubah dengan data resep', () {
      final recipe = Recipe.fromJson(recipeJson());
      final draft = RecipeDraft.fromRecipe(recipe);

      expect(draft.title, recipe.title);
      expect(draft.ingredients, recipe.ingredients);
      expect(draft.cookTimeMinutes, 15);
      expect(draft.diet, RecipeDiet.vegetarian);
      expect(draft.notes, 'Pakai kecap manis');
      expect(draft.isPublic, isFalse);
      expect(draft.toJson()['ingredients'], recipe.ingredients);
    });

    test('batas waktu masak sama dengan validator di Django', () {
      expect(RecipeDraft.minCookMinutes, 1);
      expect(RecipeDraft.maxCookMinutes, 1440);
    });
  });

  group('Pencarian', () {
    test('RecipeSearchFilters.toQuery hanya mengirim yang diisi', () {
      const filters = RecipeSearchFilters(
        ingredients: ' telur, nasi ',
        maxMinutes: 30,
        diet: RecipeDiet.glutenFree,
      );

      expect(filters.toQuery(), {
        'ingredients': 'telur, nasi',
        'use_pantry': '1',
        'max_minutes': 30,
        'diet': 'gluten free',
      });
      expect(filters.hasIngredients, isTrue);
    });

    test('tanpa bahan pantry, use_pantry tidak dikirim', () {
      const filters = RecipeSearchFilters(usePantry: false);

      expect(filters.toQuery()['use_pantry'], isNull);
      expect(filters.toQuery()['max_minutes'], isNull);
      expect(filters.toQuery()['diet'], isNull);
      expect(filters.hasIngredients, isFalse);
    });

    test('SpoonacularRecipe.fromJson membaca hasil find_by_ingredients', () {
      final search = RecipeSearchResult.fromJson(jsonDecode(searchJson));
      final egg = search.results.first;

      expect(egg.id, 716429);
      expect(egg.title, 'Egg Fried Rice');
      expect(egg.used, ['egg', 'rice']);
      expect(egg.missed, ['soy sauce']);
      expect(egg.ingredients, ['egg', 'rice', 'soy sauce']);
      expect(egg.minutes, 25);
      expect(egg.cookTimeLabel, '25 menit');
      expect(egg.hasImage, isTrue);
      // "lacto ovo vegetarian" tidak ada di daftar diet aplikasi.
      expect(egg.knownDiets, [RecipeDiet.glutenFree]);
    });

    test(
      'SpoonacularRecipe tanpa ingredients, waktu, dan foto tetap terbaca',
      () {
        final plain = RecipeSearchResult.fromJson(jsonDecode(searchJson))
            .results[1];

        expect(plain.ingredients, ['rice']);
        expect(plain.minutes, isNull);
        expect(plain.cookTimeLabel, isNull);
        expect(plain.hasImage, isFalse);
      },
    );

    test('toSaveJson menyusun body POST /api/recipes/save/', () {
      final egg = RecipeSearchResult.fromJson(jsonDecode(searchJson))
          .results
          .first;

      expect(egg.toSaveJson(), {
        'spoonacular_id': 716429,
        'title': 'Egg Fried Rice',
        'source_url': 'https://example.com/egg-fried-rice',
        'image_url': 'https://img.example.com/716429.jpg',
        'ingredients': ['egg', 'rice', 'soy sauce'],
        'cook_time_minutes': 25,
      });
    });

    test(
      'toSaveJson mengirim null untuk waktu yang tidak lolos validasi server',
      () {
        SpoonacularRecipe withMinutes(int? minutes) => SpoonacularRecipe(
          id: 1,
          title: 'A',
          ingredients: const ['x'],
          minutes: minutes,
        );

        expect(withMinutes(null).toSaveJson()['cook_time_minutes'], isNull);
        expect(withMinutes(0).toSaveJson()['cook_time_minutes'], isNull);
        expect(withMinutes(1441).toSaveJson()['cook_time_minutes'], isNull);
        expect(withMinutes(1).toSaveJson()['cook_time_minutes'], 1);
        expect(withMinutes(1440).toSaveJson()['cook_time_minutes'], 1440);
      },
    );

    test(
      'RecipeSearchResult membaca hasil lokal, error, dan resep tersimpan',
      () {
        final search = RecipeSearchResult.fromJson(jsonDecode(searchJson));

        expect(search.results, hasLength(2));
        expect(search.localResults, hasLength(1));
        expect(search.localResults.first.matched, ['telur', 'nasi']);
        expect(search.error, isNull);
        expect(search.isEmpty, isFalse);
        expect(search.isSaved(search.results[0]), isTrue);
        expect(search.isSaved(search.results[1]), isFalse);
      },
    );

    test('hasil lokal tetap terbaca ketika Spoonacular gagal', () {
      final json = jsonDecode(searchJson) as Map<String, dynamic>;
      final search = RecipeSearchResult.fromJson({
        ...json,
        'results': [],
        'error': 'Kuota harian Spoonacular habis. Coba lagi besok.',
      });

      expect(search.error, 'Kuota harian Spoonacular habis. Coba lagi besok.');
      expect(search.results, isEmpty);
      expect(search.localResults, hasLength(1));
      expect(search.isEmpty, isFalse);
    });

    test('respons kosong dibaca sebagai tidak ada hasil', () {
      final search = RecipeSearchResult.fromJson({});

      expect(search.isEmpty, isTrue);
      expect(search.error, isNull);
      expect(search.savedIds, isEmpty);
    });
  });
}
