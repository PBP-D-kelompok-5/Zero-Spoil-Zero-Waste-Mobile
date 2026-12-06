import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/recipe_alchemist/models/recipe.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/recipe_alchemist/recipe_alchemist_service.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/recipe_alchemist/recipe_detail_screen.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

import 'fake_recipe_server.dart';

/// Halaman awal dengan tombol "buka" yang membuka detail, supaya `Navigator.pop`
/// setelah hapus bisa dicek.
class _Launcher extends StatelessWidget {
  const _Launcher({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipe: recipe)),
        ),
        child: const Text('buka'),
      ),
    ),
  );
}

/// Resep diambil lewat API palsu, jadi `is_owner` dan `notes` sama seperti dari server.
Future<FakeRecipeServer> _openDetail(
  WidgetTester tester,
  int id, {
  bool loggedIn = true,
}) async {
  useTallRecipeScreen(tester);
  final server = FakeRecipeServer();
  if (loggedIn) await server.api.login('alice', 'rahasia');
  final recipe = await RecipeAlchemistService(server.api).fetchRecipe(id);
  await tester.pumpWidget(recipeTestApp(server.api, _Launcher(recipe: recipe)));
  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
  return server;
}

void main() {
  setUpAll(() => AppTheme.googleFontsEnabled = false);

  testWidgets('pemilik melihat bahan, langkah bernomor, catatan, dan aksi', (
    tester,
  ) async {
    await _openDetail(tester, 1);

    expect(find.text('Detail resep'), findsOneWidget);
    expect(find.text('Nasi Goreng Sisa Sayur'), findsOneWidget);
    expect(find.text('oleh alice'), findsOneWidget);
    expect(find.text('15 menit'), findsOneWidget);
    expect(find.text('Vegetarian'), findsOneWidget);
    expect(find.text('Pribadi'), findsOneWidget);

    expect(find.text('2 butir telur'), findsOneWidget);
    expect(find.text('nasi'), findsOneWidget);
    expect(find.text('bayam'), findsOneWidget);

    // Baris kosong di langkah dibuang, sisanya dinomori.
    expect(find.text('1.'), findsOneWidget);
    expect(find.text('Tumis bawang.'), findsOneWidget);
    expect(find.text('2.'), findsOneWidget);
    expect(find.text('Masukkan nasi dan bayam.'), findsOneWidget);
    expect(find.text('3.'), findsOneWidget);
    expect(find.text('Angkat.'), findsOneWidget);

    expect(find.byKey(const Key('recipe-detail-notes')), findsOneWidget);
    expect(find.text('Pakai kecap manis'), findsOneWidget);
    expect(find.byKey(const Key('recipe-detail-edit')), findsOneWidget);
    expect(find.byKey(const Key('recipe-detail-delete')), findsOneWidget);
  });

  testWidgets('resep orang lain: tanpa ubah, hapus, dan catatan pribadi', (
    tester,
  ) async {
    await _openDetail(tester, 2);

    expect(find.text('Egg Fried Rice'), findsOneWidget);
    expect(find.text('oleh bob'), findsOneWidget);
    expect(find.text('1 jam 15 menit'), findsOneWidget);
    expect(find.text('Bebas gluten'), findsOneWidget);
    expect(find.text('Spoonacular'), findsOneWidget);
    expect(find.text('Publik'), findsOneWidget);
    expect(find.text('https://example.com/egg-fried-rice'), findsOneWidget);

    expect(find.byKey(const Key('recipe-detail-edit')), findsNothing);
    expect(find.byKey(const Key('recipe-detail-delete')), findsNothing);
    expect(find.byKey(const Key('recipe-detail-notes')), findsNothing);
  });

  testWidgets('tamu melihat resep publik tanpa aksi pemilik', (tester) async {
    await _openDetail(tester, 3, loggedIn: false);

    expect(find.text('Tumis Kangkung'), findsOneWidget);
    expect(find.byKey(const Key('recipe-detail-edit')), findsNothing);
    expect(find.byKey(const Key('recipe-detail-delete')), findsNothing);
    expect(find.text('Belum ada langkah memasak.'), findsOneWidget);
  });

  testWidgets('pemilik tanpa langkah diajak menambahkannya', (tester) async {
    await _openDetail(tester, 3);

    expect(
      find.textContaining('Ketuk ikon ubah untuk menambahkannya'),
      findsOneWidget,
    );
    // Catatan kosong tidak menampilkan kartu catatan.
    expect(find.byKey(const Key('recipe-detail-notes')), findsNothing);
  });

  testWidgets('hapus: Batal menutup dialog tanpa menghapus', (tester) async {
    final server = await _openDetail(tester, 1);

    await tester.tap(find.byKey(const Key('recipe-detail-delete')));
    await tester.pumpAndSettle();
    expect(find.text('Hapus resep?'), findsOneWidget);
    expect(
      find.text(
        'Nasi Goreng Sisa Sayur akan dihapus dan tidak bisa dikembalikan.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('recipe-delete-cancel')));
    await tester.pumpAndSettle();

    expect(find.text('Hapus resep?'), findsNothing);
    expect(find.byKey(const Key('recipe-detail-title')), findsOneWidget);
    expect(server.recipe(1), isNotNull);
    expect(server.requestsTo('DELETE', '/api/recipes/1/'), isEmpty);
  });

  testWidgets('hapus: konfirmasi mengirim DELETE lalu kembali', (tester) async {
    final server = await _openDetail(tester, 1);

    await tester.tap(find.byKey(const Key('recipe-detail-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('recipe-delete-confirm')));
    await tester.pumpAndSettle();

    expect(server.requestsTo('DELETE', '/api/recipes/1/'), hasLength(1));
    expect(server.recipe(1), isNull);
    expect(find.byKey(const Key('recipe-detail-title')), findsNothing);
    expect(find.text('buka'), findsOneWidget);
    expect(find.text('Nasi Goreng Sisa Sayur dihapus.'), findsOneWidget);
  });

  testWidgets('hapus gagal: pesan error dan tetap di detail', (tester) async {
    final server = await _openDetail(tester, 1);
    server.failures['DELETE /api/recipes/1/'] = 500;

    await tester.tap(find.byKey(const Key('recipe-detail-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('recipe-delete-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Terjadi kesalahan di server.'), findsOneWidget);
    expect(find.byKey(const Key('recipe-detail-title')), findsOneWidget);
    expect(server.recipe(1), isNotNull);
  });

  testWidgets('ubah: form terisi, lalu detail menampilkan hasil simpan', (
    tester,
  ) async {
    final server = await _openDetail(tester, 1);

    await tester.tap(find.byKey(const Key('recipe-detail-edit')));
    await tester.pumpAndSettle();
    expect(find.text('Ubah resep'), findsOneWidget);
    expect(
      find.widgetWithText(TextFormField, 'Nasi Goreng Sisa Sayur'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const Key('recipe-form-title')),
      'Nasi Goreng Spesial',
    );
    await tester.tap(find.byKey(const Key('recipe-form-submit')));
    await tester.pumpAndSettle();

    expect(
      server.lastBody('PUT', '/api/recipes/1/')['title'],
      'Nasi Goreng Spesial',
    );
    expect(find.text('Ubah resep'), findsNothing);
    expect(find.text('Nasi Goreng Spesial'), findsOneWidget);
    expect(find.text('Nasi Goreng Sisa Sayur'), findsNothing);
  });
}