import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zero_spoil_zero_waste_mobile/core/api_client.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/recipe_alchemist/models/recipe_choices.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/recipe_alchemist/models/recipe_draft.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/recipe_alchemist/models/recipe_search.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/recipe_alchemist/recipe_alchemist_service.dart';

import 'recipe_fixtures.dart';

/// Service dengan klien palsu; semua request yang masuk dicatat di [requests].
({RecipeAlchemistService service, List<http.Request> requests}) _setup(
  http.Response Function(http.Request request) respond,
) {
  final requests = <http.Request>[];
  final api = ApiClient(
    baseUrl: 'https://example.test',
    httpClient: MockClient((request) async {
      requests.add(request);
      return respond(request);
    }),
  );
  return (service: RecipeAlchemistService(api), requests: requests);
}

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  test('fetchRecipes sends the scope and parses the list', () async {
    final t = _setup((_) => http.Response(recipesJson, 200));

    final recipes = await t.service.fetchRecipes(RecipeScope.community);

    expect(t.requests.single.method, 'GET');
    expect(t.requests.single.url.path, '/api/recipes/');
    expect(t.requests.single.url.queryParameters, {'scope': 'community'});
    expect(recipes, hasLength(3));
    expect(recipes.first.username, 'alice');
  });

  test('fetchRecipes for mine uses scope=mine', () async {
    final t = _setup((_) => http.Response('[]', 200));

    await t.service.fetchRecipes(RecipeScope.mine);

    expect(t.requests.single.url.queryParameters['scope'], 'mine');
  });

  test('fetchRecipe requests the detail endpoint', () async {
    final t = _setup((_) => _json(recipeJson()));

    final recipe = await t.service.fetchRecipe(1);

    expect(t.requests.single.url.path, '/api/recipes/1/');
    expect(recipe.isOwner, isTrue);
    expect(recipe.notes, 'Pakai kecap manis');
  });

  test('fetchRecipe rejects a non-object response', () async {
    final t = _setup((_) => http.Response('[]', 200));

    expect(t.service.fetchRecipe(1), throwsFormatException);
  });

  test('createRecipe posts the draft JSON', () async {
    final t = _setup((_) => _json(recipeJson(), 201));
    final draft = RecipeDraft(
      title: '  Nasi Goreng  ',
      ingredients: '2 butir telur\n\nnasi\n',
      cookTimeMinutes: 15,
      diet: RecipeDiet.glutenFree,
      isPublic: true,
    );

    final recipe = await t.service.createRecipe(draft);

    final request = t.requests.single;
    expect(request.method, 'POST');
    expect(request.url.path, '/api/recipes/');
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    expect(body['title'], 'Nasi Goreng');
    expect(body['ingredients'], '2 butir telur\nnasi');
    expect(body['cook_time_minutes'], 15);
    expect(body['diet'], 'gluten free');
    expect(body['is_public'], isTrue);
    expect(recipe.id, 1);
  });

  test('updateRecipe puts the draft JSON to the detail endpoint', () async {
    final t = _setup((_) => _json(recipeJson({'title': 'Baru'})));

    final recipe = await t.service.updateRecipe(1, RecipeDraft(title: 'Baru'));

    expect(t.requests.single.method, 'PUT');
    expect(t.requests.single.url.path, '/api/recipes/1/');
    expect(recipe.title, 'Baru');
  });

  test('deleteRecipe sends DELETE and accepts an empty 204', () async {
    final t = _setup((_) => http.Response('', 204));

    await t.service.deleteRecipe(1);

    expect(t.requests.single.method, 'DELETE');
    expect(t.requests.single.url.path, '/api/recipes/1/');
  });

  test(
    'search sends the filters as query parameters and parses the result',
    () async {
      final t = _setup((_) => http.Response(searchJson, 200));

      final result = await t.service.search(
        const RecipeSearchFilters(
          ingredients: ' telur, nasi ',
          maxMinutes: 30,
          diet: RecipeDiet.glutenFree,
        ),
      );

      expect(t.requests.single.url.path, '/api/recipes/search/');
      expect(t.requests.single.url.queryParameters, {
        'ingredients': 'telur, nasi',
        'use_pantry': '1',
        'max_minutes': '30',
        'diet': 'gluten free',
      });
      expect(result.results, hasLength(2));
      expect(result.localResults.single.matched, ['telur', 'nasi']);
      expect(result.savedIds, {716429});
    },
  );

  test(
    'search keeps local results when Spoonacular reports an error',
    () async {
      final body = jsonDecode(searchJson) as Map<String, dynamic>
        ..['results'] = []
        ..['error'] = 'Kuota Spoonacular habis.';
      final t = _setup((_) => _json(body));

      final result = await t.service.search(
        const RecipeSearchFilters(ingredients: 'telur', usePantry: false),
      );

      expect(
        t.requests.single.url.queryParameters.containsKey('use_pantry'),
        isFalse,
      );
      expect(result.error, 'Kuota Spoonacular habis.');
      expect(result.results, isEmpty);
      expect(result.localResults, hasLength(1));
    },
  );

  test('saveFromSpoonacular posts the save payload', () async {
    final t = _setup((_) => _json(recipeJson({'id': 7}), 201));
    const recipe = SpoonacularRecipe(
      id: 716429,
      title: 'Egg Fried Rice',
      ingredients: ['egg', 'rice'],
      minutes: 25,
      sourceUrl: 'https://example.com/egg-fried-rice',
    );

    final saved = await t.service.saveFromSpoonacular(recipe);

    expect(t.requests.single.method, 'POST');
    expect(t.requests.single.url.path, '/api/recipes/save/');
    final body = jsonDecode(t.requests.single.body) as Map<String, dynamic>;
    expect(body['spoonacular_id'], 716429);
    expect(body['cook_time_minutes'], 25);
    expect(saved.id, 7);
  });

  test('a guest gets 403 and isUnauthorized covers it', () async {
    final t = _setup(
      (_) => _json({'detail': 'Kredensial otentikasi tidak diberikan.'}, 403),
    );

    await expectLater(
      t.service.saveFromSpoonacular(
        const SpoonacularRecipe(id: 1, title: 'X', ingredients: []),
      ),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 403)
            .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue),
      ),
    );
  });

  test('field errors from a 400 are available via fieldError', () async {
    final t = _setup(
      (_) => _json({
        'cook_time_minutes': [
          'Pastikan nilai ini lebih besar atau sama dengan 1.',
        ],
      }, 400),
    );

    await expectLater(
      t.service.createRecipe(RecipeDraft(title: 'X', cookTimeMinutes: 0)),
      throwsA(
        isA<ApiException>().having(
          (e) => e.fieldError('cook_time_minutes'),
          'cook_time_minutes error',
          contains('lebih besar'),
        ),
      ),
    );
  });

  group('recipeAlchemistErrorText', () {
    test('uses the Indonesian message for 429', () {
      expect(
        recipeAlchemistErrorText(
          const ApiException(429, 'Request was throttled.'),
        ),
        'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.',
      );
    });

    test('passes through other API messages', () {
      expect(
        recipeAlchemistErrorText(
          const ApiException(404, 'Data tidak ditemukan.'),
        ),
        'Data tidak ditemukan.',
      );
    });

    test('falls back for unknown errors', () {
      expect(
        recipeAlchemistErrorText(StateError('x')),
        'Terjadi kesalahan. Coba lagi.',
      );
    });
  });
}
