import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/recipe_alchemist/recipe_alchemist_screen.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

import 'fake_recipe_server.dart';

const _listPath = '/api/recipes/';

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

Future<void> _openTab(WidgetTester tester, String label) async {
  // Tab berbentuk tombol bisa ada di luar layar sempit; geser dulu ke tab itu.
  await tester.ensureVisible(find.widgetWithText(Tab, label));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(Tab, label));
  await tester.pumpAndSettle();
}

/// Scope dari semua `GET /api/recipes/` yang sudah terkirim.
List<String?> _scopes(FakeRecipeServer server) => server
    .requestsTo('GET', _listPath)
    .map((request) => request.url.queryParameters['scope'])
    .toList();

void main() {
  setUpAll(() => AppTheme.googleFontsEnabled = false);

  testWidgets('tiga tab tampil dan tab Cari terbuka lebih dulu', (
    tester,
  ) async {
    final server = await _open(tester);

    expect(find.widgetWithText(Tab, 'Cari resep'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'Koleksi saya'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'Komunitas'), findsOneWidget);
    expect(find.byKey(const Key('recipe-search-submit')), findsOneWidget);
    // Daftar baru dimuat saat tab-nya dibuka.
    expect(server.requestsTo('GET', _listPath), isEmpty);
  });

  testWidgets('tamu: Koleksi Saya meminta masuk, Komunitas tetap terbuka', (
    tester,
  ) async {
    final server = await _open(tester, loggedIn: false);

    await _openTab(tester, 'Koleksi saya');
    expect(
      find.textContaining('Koleksi resep bersifat pribadi'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('recipe-add')), findsNothing);
    expect(_scopes(server), isNot(contains('mine')));

    await _openTab(tester, 'Komunitas');
    expect(_scopes(server), ['community']);
    expect(find.text('Egg Fried Rice'), findsOneWidget);
    expect(find.text('Tumis Kangkung'), findsOneWidget);
    // Resep pribadi tidak pernah sampai ke tamu.
    expect(find.text('Nasi Goreng Sisa Sayur'), findsNothing);
    // Tamu bukan pemilik: tidak ada tag Publik/Pribadi.
    expect(find.text('Publik'), findsNothing);
    expect(find.text('Pribadi'), findsNothing);
  });

  testWidgets('Koleksi Saya memuat resep sendiri dengan scope=mine', (
    tester,
  ) async {
    final server = await _open(tester);

    await _openTab(tester, 'Koleksi saya');

    expect(_scopes(server), ['mine']);
    expect(find.byKey(const Key('recipe-card-1')), findsOneWidget);
    expect(find.byKey(const Key('recipe-card-3')), findsOneWidget);
    expect(find.byKey(const Key('recipe-card-2')), findsNothing);
    expect(find.text('Nasi Goreng Sisa Sayur'), findsOneWidget);
    expect(find.text('Tumis Kangkung'), findsOneWidget);
    expect(find.text('Egg Fried Rice'), findsNothing);
    // Resep sendiri diberi tag; nama pemilik disembunyikan di koleksi pribadi.
    expect(find.text('Pribadi'), findsOneWidget);
    expect(find.text('Publik'), findsOneWidget);
    expect(find.textContaining('oleh '), findsNothing);
    expect(find.byKey(const Key('recipe-add')), findsOneWidget);
  });

  testWidgets('Komunitas menampilkan pemilik dan menandai resep sendiri', (
    tester,
  ) async {
    await _open(tester);

    await _openTab(tester, 'Komunitas');

    expect(find.text('Egg Fried Rice'), findsOneWidget);
    expect(find.text('Tumis Kangkung'), findsOneWidget);
    expect(find.text('Nasi Goreng Sisa Sayur'), findsNothing);
    expect(find.text('oleh bob'), findsOneWidget);
    expect(find.text('oleh alice'), findsOneWidget);
    // Hanya resep alice sendiri yang mendapat tag Publik.
    expect(find.text('Publik'), findsOneWidget);
    expect(find.byKey(const Key('recipe-add')), findsNothing);
  });

  testWidgets('daftar kosong menampilkan pesan yang sesuai tab', (
    tester,
  ) async {
    await _open(tester, server: FakeRecipeServer(recipes: []));

    await _openTab(tester, 'Koleksi saya');
    expect(find.textContaining('Koleksimu masih kosong'), findsOneWidget);

    await _openTab(tester, 'Komunitas');
    expect(
      find.textContaining('Belum ada resep yang dibagikan'),
      findsOneWidget,
    );
  });

  testWidgets('error server menampilkan pesan dan tombol coba lagi', (
    tester,
  ) async {
    final server = FakeRecipeServer()..failures['GET $_listPath'] = 500;
    await _open(tester, server: server);

    await _openTab(tester, 'Komunitas');
    expect(find.text('Terjadi kesalahan di server.'), findsOneWidget);
    expect(find.text('Egg Fried Rice'), findsNothing);

    server.failures.clear();
    await tester.tap(find.byKey(const Key('recipe-retry')));
    await tester.pumpAndSettle();
    expect(find.text('Egg Fried Rice'), findsOneWidget);
  });

  testWidgets('Tulis resep membuka form, lalu resep baru muncul di daftar', (
    tester,
  ) async {
    final server = await _open(tester);
    await _openTab(tester, 'Koleksi saya');

    await tester.tap(find.byKey(const Key('recipe-add')));
    await tester.pumpAndSettle();
    expect(find.text('Tulis resep'), findsWidgets);

    await tester.enterText(
      find.byKey(const Key('recipe-form-title')),
      'Sup Ayam',
    );
    await tester.enterText(
      find.byKey(const Key('recipe-form-ingredients')),
      'ayam\nwortel',
    );
    await tester.tap(find.byKey(const Key('recipe-form-submit')));
    await tester.pumpAndSettle();

    expect(server.lastBody('POST', _listPath)['title'], 'Sup Ayam');
    expect(server.recipeCount, 4);
    // Kembali ke daftar, yang dimuat ulang dan sekarang memuat resep baru.
    expect(find.byKey(const Key('recipe-form-title')), findsNothing);
    expect(find.text('Sup Ayam'), findsOneWidget);
    expect(_scopes(server), ['mine', 'mine']);
  });

  testWidgets('ketuk kartu membuka detail; hapus mengeluarkannya dari daftar', (
    tester,
  ) async {
    final server = await _open(tester);
    await _openTab(tester, 'Koleksi saya');

    await tester.tap(find.byKey(const Key('recipe-card-3')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('recipe-detail-title')), findsOneWidget);
    expect(find.text('Detail resep'), findsOneWidget);

    await tester.tap(find.byKey(const Key('recipe-detail-delete')));
    await tester.pumpAndSettle();
    expect(find.text('Hapus resep?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('recipe-delete-confirm')));
    await tester.pumpAndSettle();

    expect(server.recipe(3), isNull);
    expect(find.byKey(const Key('recipe-detail-title')), findsNothing);
    expect(find.byKey(const Key('recipe-card-3')), findsNothing);
    expect(find.byKey(const Key('recipe-card-1')), findsOneWidget);
  });
}