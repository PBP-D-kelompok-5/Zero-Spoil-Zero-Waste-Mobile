import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/recipe_alchemist/recipe_alchemist_screen.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

import 'fake_recipe_server.dart';

const _searchPath = '/api/recipes/search/';
const _savePath = '/api/recipes/save/';

Future<FakeRecipeServer> _open(
  WidgetTester tester, {
  bool loggedIn = true,
  FakeRecipeServer? server,
}) async {
  useTallRecipeScreen(tester);
  final fake = server ?? FakeRecipeServer();
  if (loggedIn) await fake.api.login('alice', 'rahasia');
  await tester.pumpWidget(
    recipeTestApp(fake.api, const RecipeAlchemistScreen()),
  );
  await tester.pumpAndSettle();
  return fake;
}

Future<void> _submit(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('recipe-search-submit')));
  await tester.pumpAndSettle();
}

Future<void> _search(
  WidgetTester tester, [
  String ingredients = 'telur, nasi',
]) async {
  await tester.enterText(
    find.byKey(const Key('recipe-search-ingredients')),
    ingredients,
  );
  await _submit(tester);
}

Future<void> _choose(WidgetTester tester, String fieldKey, String label) async {
  await tester.tap(find.byKey(Key(fieldKey)));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Map<String, String> _lastQuery(FakeRecipeServer server) =>
    server.requestsTo('GET', _searchPath).last.url.queryParameters;

void main() {
  setUpAll(() => AppTheme.googleFontsEnabled = false);

  testWidgets('tamu tanpa bahan mendapat petunjuk dan tidak memanggil API', (
    tester,
  ) async {
    final server = await _open(tester, loggedIn: false);

    await _submit(tester);

    expect(
      find.text('Isi bahan dulu, mis. "telur, nasi, bayam".'),
      findsOneWidget,
    );
    expect(server.requestsTo('GET', _searchPath), isEmpty);
  });

  testWidgets('tamu: bahan Death Clock dinonaktifkan dan tidak dikirim', (
    tester,
  ) async {
    final server = await _open(tester, loggedIn: false);
    server.searchResponse['saved_ids'] = [];

    expect(find.text('Masuk untuk memakai inventarismu.'), findsOneWidget);
    final pantry = tester.widget<SwitchListTile>(
      find.byKey(const Key('recipe-search-pantry')),
    );
    expect(pantry.value, isFalse);
    expect(pantry.onChanged, isNull);

    await _search(tester);

    // Hanya bahan ketikan; filter kosong dan use_pantry tidak dikirim.
    expect(_lastQuery(server), {'ingredients': 'telur, nasi'});
  });

  testWidgets('login tanpa bahan ketikan tetap mencari dengan bahan pantry', (
    tester,
  ) async {
    final server = await _open(tester);

    await _submit(tester);

    expect(_lastQuery(server), {'use_pantry': '1'});
    expect(find.byKey(const Key('recipe-search-hint')), findsNothing);
  });

  testWidgets('login: pantry dimatikan dan bahan kosong memunculkan petunjuk', (
    tester,
  ) async {
    final server = await _open(tester);

    await tester.tap(find.byKey(const Key('recipe-search-pantry')));
    await tester.pumpAndSettle();
    await _submit(tester);

    expect(
      find.text('Isi bahan dulu, atau aktifkan bahan dari Death Clock.'),
      findsOneWidget,
    );
    expect(server.requestsTo('GET', _searchPath), isEmpty);
  });

  testWidgets('hasil Spoonacular dan resep lokal ditampilkan', (tester) async {
    final server = await _open(tester);

    await _search(tester);

    expect(_lastQuery(server), {
      'ingredients': 'telur, nasi',
      'use_pantry': '1',
    });
    expect(find.text('Dari Spoonacular · 2'), findsOneWidget);
    expect(find.text('Di koleksi dan komunitas · 1'), findsOneWidget);
    expect(find.text('Egg Fried Rice'), findsOneWidget);
    expect(find.text('Plain Rice'), findsOneWidget);
    expect(find.text('Sudah ada: egg, rice'), findsOneWidget);
    expect(find.text('Kurang: soy sauce'), findsOneWidget);
    expect(find.text('25 menit'), findsOneWidget);
    expect(find.byKey(const Key('recipe-local-1')), findsOneWidget);
    expect(find.text('Cocok: telur, nasi'), findsOneWidget);
  });

  testWidgets('filter waktu masak dan diet dikirim sebagai query', (
    tester,
  ) async {
    final server = await _open(tester, loggedIn: false);

    await _choose(tester, 'recipe-search-time', '≤ 30 menit');
    await _choose(tester, 'recipe-search-diet', 'Bebas gluten');
    await _search(tester);

    expect(_lastQuery(server), {
      'ingredients': 'telur, nasi',
      'max_minutes': '30',
      'diet': 'gluten free',
    });
  });

  testWidgets('resep yang sudah tersimpan ditandai Tersimpan', (tester) async {
    await _open(tester);

    await _search(tester);

    // saved_ids berisi 716429 (Egg Fried Rice); Plain Rice (99) masih bisa disimpan.
    expect(find.text('Tersimpan'), findsOneWidget);
    expect(find.text('Simpan'), findsOneWidget);
  });

  testWidgets('menyimpan resep mengirim POST save dan tombol jadi Tersimpan', (
    tester,
  ) async {
    final server = await _open(tester);
    await _search(tester);

    await tester.tap(find.byKey(const Key('recipe-save-99')));
    await tester.pumpAndSettle();

    final body = server.lastBody('POST', _savePath);
    expect(body['spoonacular_id'], 99);
    expect(body['title'], 'Plain Rice');
    expect(body['ingredients'], ['rice']);
    expect(body['cook_time_minutes'], isNull);
    expect(find.text('Plain Rice disimpan ke Koleksi Saya.'), findsOneWidget);
    expect(find.text('Tersimpan'), findsNWidgets(2));
    expect(find.text('Simpan'), findsNothing);

    // Resep tersimpan muncul di Koleksi Saya (id baru = 4).
    await tester.tap(find.widgetWithText(Tab, 'Koleksi Saya'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('recipe-card-4')), findsOneWidget);
  });

  testWidgets('tamu menekan Simpan diminta masuk, tanpa memanggil API', (
    tester,
  ) async {
    final server = await _open(tester, loggedIn: false);
    server.searchResponse['saved_ids'] = [];
    await _search(tester);

    await tester.tap(find.byKey(const Key('recipe-save-99')));
    await tester.pumpAndSettle();

    expect(find.text('Masuk dulu'), findsOneWidget);
    expect(
      find.text('Masuk dulu untuk menyimpan resep ke koleksimu.'),
      findsOneWidget,
    );
    expect(server.requestsTo('POST', _savePath), isEmpty);

    await tester.tap(find.byKey(const Key('recipe-login-cancel')));
    await tester.pumpAndSettle();
    expect(find.text('Masuk dulu'), findsNothing);
    expect(find.text('Simpan'), findsNWidgets(2));
  });

  testWidgets('gagal menyimpan menampilkan pesan dan tombol tetap Simpan', (
    tester,
  ) async {
    final server = await _open(tester);
    server.failures['POST $_savePath'] = 500;
    await _search(tester);

    await tester.tap(find.byKey(const Key('recipe-save-99')));
    await tester.pumpAndSettle();

    expect(find.text('Terjadi kesalahan di server.'), findsOneWidget);
    expect(find.text('Simpan'), findsOneWidget);
    expect(find.text('Tersimpan'), findsOneWidget);
  });

  testWidgets('error Spoonacular menampilkan banner dan tetap memuat lokal', (
    tester,
  ) async {
    final server = await _open(tester);
    server.searchResponse
      ..['results'] = []
      ..['error'] = 'Kuota harian Spoonacular habis.';

    await _search(tester);

    expect(find.byKey(const Key('recipe-search-error')), findsOneWidget);
    expect(find.text('Kuota harian Spoonacular habis.'), findsOneWidget);
    expect(find.byKey(const Key('recipe-local-1')), findsOneWidget);
    expect(find.byKey(const Key('recipe-search-empty')), findsNothing);
    expect(find.textContaining('Dari Spoonacular'), findsNothing);
  });

  testWidgets('tanpa hasil menampilkan pesan kosong', (tester) async {
    final server = await _open(tester);
    server.searchResponse
      ..['results'] = []
      ..['local_results'] = [];

    await _search(tester);

    expect(find.byKey(const Key('recipe-search-empty')), findsOneWidget);
  });

  testWidgets('request pencarian yang gagal menampilkan pesan 429 berbahasa '
      'Indonesia', (tester) async {
    final server = await _open(tester);
    server.failures['GET $_searchPath'] = 429;

    await _search(tester);

    expect(find.byKey(const Key('recipe-search-failure')), findsOneWidget);
    expect(
      find.text('Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.'),
      findsOneWidget,
    );
    expect(find.text('Egg Fried Rice'), findsNothing);
  });

  testWidgets('ketuk hasil lokal membuka detail resep', (tester) async {
    await _open(tester);
    await _search(tester);

    await tester.tap(find.byKey(const Key('recipe-local-1')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('recipe-detail-title')), findsOneWidget);
    expect(find.text('Nasi Goreng Sisa Sayur'), findsOneWidget);
    expect(find.byKey(const Key('recipe-detail-edit')), findsOneWidget);
  });
}