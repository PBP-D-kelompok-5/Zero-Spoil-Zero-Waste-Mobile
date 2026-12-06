import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:zero_spoil_zero_waste_mobile/core/api_client.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

import 'recipe_fixtures.dart';

/// Server palsu yang meniru `/api/recipes/` di Django (lihat recipe_alchemist/api_views.py):
/// daftar per scope, detail, tulis/ubah/hapus, pencarian, dan simpan dari Spoonacular.
/// Data disimpan di memori, jadi tes bisa memeriksa isi "database" setelah aksi.
///
/// Pengguna yang login selalu `alice`. Dari fixtures: resep 1 dan 3 miliknya, resep 2 milik
/// bob. Tamu (belum login) mendapat 403 untuk scope `mine` dan semua aksi tulis, dan tidak
/// pernah menjadi pemilik, sama seperti DRF `IsAuthenticatedOrReadOnly`.
class FakeRecipeServer {
  FakeRecipeServer({List<Map<String, dynamic>>? recipes}) {
    final initial =
        recipes ??
        (jsonDecode(recipesJson) as List).cast<Map<String, dynamic>>();
    for (final recipe in initial) {
      _recipes[recipe['id'] as int] = Map<String, dynamic>.of(recipe);
    }
    _nextId = _recipes.keys.fold(0, (max, id) => id > max ? id : max) + 1;
    searchResponse = jsonDecode(searchJson) as Map<String, dynamic>;
  }

  static const user = 'alice';

  final _recipes = <int, Map<String, dynamic>>{};
  late int _nextId;
  bool _loggedIn = false;

  /// Semua request yang diterima, berurutan.
  final requests = <http.Request>[];

  /// Paksa balasan error untuk `'METHOD /path/'`, mis. `{'GET /api/recipes/': 500}`.
  final failures = <String, int>{};

  /// Error per field yang dikembalikan `POST/PUT recipes/` (status 400), bila diisi.
  Map<String, List<String>>? fieldErrors;

  /// Isi balasan `GET search/`. Boleh diubah per tes, mis. untuk mengisi `error`.
  late Map<String, dynamic> searchResponse;

  late final ApiClient api = ApiClient(
    baseUrl: 'https://pws.example',
    httpClient: MockClient(_handle),
  );

  /// Isi "database" saat ini (data mentah, belum disesuaikan dengan pengguna).
  Map<String, dynamic>? recipe(int id) => _recipes[id];
  int get recipeCount => _recipes.length;

  /// Request ke path tertentu, mis. `requestsTo('POST', '/api/recipes/')`.
  List<http.Request> requestsTo(String method, String path) => requests
      .where((request) => request.method == method && request.url.path == path)
      .toList();

  /// Body JSON request terakhir ke [method] [path].
  Map<String, dynamic> lastBody(String method, String path) =>
      jsonDecode(requestsTo(method, path).last.body) as Map<String, dynamic>;

  Future<http.Response> _handle(http.Request request) async {
    requests.add(request);
    final method = request.method;
    final path = request.url.path;

    final failure = failures['$method $path'];
    if (failure != null) return http.Response('error', failure);

    if (path == '/api/auth/login/') {
      _loggedIn = true;
      return _json({
        'user': {'id': 1, 'username': user},
        'csrf_token': 'token',
      });
    }
    if (path == '/api/auth/csrf/') return _json({'csrf_token': 'token'});

    const base = '/api/recipes';
    if (path == '$base/') {
      return method == 'POST' ? _create(_body(request)) : _list(request.url);
    }
    if (path == '$base/search/') return _json(searchResponse);
    if (path == '$base/save/') return _save(_body(request));

    final match = RegExp('^$base/(\\d+)/\$').firstMatch(path);
    final recipe = match == null ? null : _recipes[int.parse(match.group(1)!)];
    if (recipe == null) return _json({'detail': 'Data tidak ditemukan.'}, 404);

    switch (method) {
      case 'GET':
        return _isVisible(recipe)
            ? _json(_present(recipe))
            : _json({'detail': 'Data tidak ditemukan.'}, 404);
      case 'PUT':
        if (!_loggedIn) return _guestDenied();
        if (!_isOwner(recipe)) {
          return _json({'detail': 'Data tidak ditemukan.'}, 404);
        }
        return _update(recipe, _body(request));
      case 'DELETE':
        if (!_loggedIn) return _guestDenied();
        if (!_isOwner(recipe)) {
          return _json({'detail': 'Data tidak ditemukan.'}, 404);
        }
        _recipes.remove(recipe['id']);
        return http.Response('', 204);
    }
    return _json({'detail': 'Metode tidak diizinkan.'}, 405);
  }

  bool _isOwner(Map<String, dynamic> recipe) =>
      _loggedIn && recipe['username'] == user;

  bool _isVisible(Map<String, dynamic> recipe) =>
      recipe['is_public'] == true || _isOwner(recipe);

  /// Resep seperti yang dikirim `RecipeSerializer`: `is_owner` mengikuti pengguna, dan
  /// `notes` dibuang dari resep milik orang lain.
  Map<String, dynamic> _present(Map<String, dynamic> recipe) {
    final data = Map<String, dynamic>.of(recipe);
    data['is_owner'] = _isOwner(recipe);
    if (!_isOwner(recipe)) data.remove('notes');
    return data;
  }

  http.Response _guestDenied() =>
      _json({'detail': 'Kredensial otentikasi tidak diberikan.'}, 403);

  http.Response _list(Uri url) {
    final scope = url.queryParameters['scope'] ?? 'community';
    if (scope == 'mine') {
      if (!_loggedIn) return _guestDenied();
      return _json([
        for (final recipe in _recipes.values)
          if (_isOwner(recipe)) _present(recipe),
      ]);
    }
    return _json([
      for (final recipe in _recipes.values)
        if (recipe['is_public'] == true) _present(recipe),
    ]);
  }

  http.Response _create(Map<String, dynamic> body) {
    if (!_loggedIn) return _guestDenied();
    final errors = _validate(body);
    if (errors != null) return _json(errors, 400);
    final recipe = <String, dynamic>{
      'id': _nextId++,
      'username': user,
      'source': 'CUSTOM',
      'spoonacular_id': null,
      'source_url': '',
      'image_url': '',
    };
    _apply(recipe, body);
    _recipes[recipe['id'] as int] = recipe;
    return _json(_present(recipe), 201);
  }

  http.Response _update(
    Map<String, dynamic> recipe,
    Map<String, dynamic> body,
  ) {
    final errors = _validate(body);
    if (errors != null) return _json(errors, 400);
    _apply(recipe, body);
    return _json(_present(recipe));
  }

  Map<String, List<String>>? _validate(Map<String, dynamic> body) {
    if (fieldErrors != null) return fieldErrors;
    if ((body['title'] as String? ?? '').trim().isEmpty) {
      return {
        'title': ['Bidang ini tidak boleh kosong.'],
      };
    }
    return null;
  }

  /// Simpan field dari body, lalu hitung field turunan seperti serializer Django.
  void _apply(Map<String, dynamic> recipe, Map<String, dynamic> body) {
    final ingredients = (body['ingredients'] as String? ?? '').trim();
    final now = DateTime.now().toIso8601String();
    recipe
      ..['title'] = (body['title'] as String).trim()
      ..['ingredients'] = ingredients
      ..['ingredient_list'] = ingredients
          .split('\n')
          .where((line) => line.trim().isNotEmpty)
          .toList()
      ..['instructions'] = body['instructions'] ?? ''
      ..['cook_time_minutes'] = body['cook_time_minutes']
      ..['diet'] = body['diet'] ?? ''
      ..['notes'] = body['notes'] ?? ''
      ..['is_public'] = body['is_public'] ?? false
      ..['created_at'] ??= now
      ..['updated_at'] = now;
  }

  /// `POST save/`: 201 bila baru disimpan, 200 bila resep itu sudah ada di koleksi.
  http.Response _save(Map<String, dynamic> body) {
    if (!_loggedIn) return _guestDenied();
    final spoonacularId = body['spoonacular_id'] as int;
    for (final recipe in _recipes.values) {
      if (recipe['username'] == user &&
          recipe['spoonacular_id'] == spoonacularId) {
        return _json(_present(recipe));
      }
    }
    final ingredients = (body['ingredients'] as List).cast<String>();
    final now = DateTime.now().toIso8601String();
    final recipe = <String, dynamic>{
      'id': _nextId++,
      'title': body['title'],
      'username': user,
      'source': 'SPOONACULAR',
      'spoonacular_id': spoonacularId,
      'source_url': body['source_url'] ?? '',
      'image_url': body['image_url'] ?? '',
      'ingredients': ingredients.join('\n'),
      'ingredient_list': ingredients,
      'instructions': '',
      'cook_time_minutes': body['cook_time_minutes'],
      'diet': '',
      'notes': '',
      'is_public': false,
      'created_at': now,
      'updated_at': now,
    };
    _recipes[recipe['id'] as int] = recipe;
    return _json(_present(recipe), 201);
  }

  static Map<String, dynamic> _body(http.Request request) =>
      request.body.isEmpty
      ? const {}
      : jsonDecode(request.body) as Map<String, dynamic>;

  static http.Response _json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

/// Aplikasi minimal untuk widget test: Provider [ApiClient] + tema aplikasi.
Widget recipeTestApp(ApiClient api, Widget home) =>
    ChangeNotifierProvider<ApiClient>.value(
      value: api,
      child: MaterialApp(theme: AppTheme.dark(), home: home),
    );

/// Layar tinggi supaya form dan hasil pencarian yang panjang ikut dirender.
void useTallRecipeScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(420, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}