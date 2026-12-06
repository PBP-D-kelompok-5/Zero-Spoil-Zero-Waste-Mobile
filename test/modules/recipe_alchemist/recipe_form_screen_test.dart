import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/recipe_alchemist/models/recipe.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/recipe_alchemist/models/recipe_choices.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/recipe_alchemist/recipe_alchemist_service.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/recipe_alchemist/recipe_form_screen.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

import 'fake_recipe_server.dart';

const _listPath = '/api/recipes/';

/// Halaman awal dengan tombol "buka" yang membuka form, supaya hasil `Navigator.pop`
/// (resep yang tersimpan) bisa dicek.
class _Launcher extends StatelessWidget {
  const _Launcher({required this.recipe, required this.onResult});

  final Recipe? recipe;
  final ValueChanged<Recipe?> onResult;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () async {
          final result = await Navigator.of(context).push<Recipe>(
            MaterialPageRoute(builder: (_) => RecipeFormScreen(recipe: recipe)),
          );
          onResult(result);
        },
        child: const Text('buka'),
      ),
    ),
  );
}

Future<FakeRecipeServer> _openForm(
  WidgetTester tester, {
  int? editId,
  ValueChanged<Recipe?>? onResult,
}) async {
  useTallRecipeScreen(tester);
  final server = FakeRecipeServer();
  await server.api.login('alice', 'rahasia');
  final recipe = editId == null
      ? null
      : await RecipeAlchemistService(server.api).fetchRecipe(editId);
  await tester.pumpWidget(
    recipeTestApp(
      server.api,
      _Launcher(recipe: recipe, onResult: onResult ?? (_) {}),
    ),
  );
  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
  return server;
}

Future<void> _type(WidgetTester tester, String fieldKey, String text) =>
    tester.enterText(find.byKey(Key(fieldKey)), text);

Future<void> _submit(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('recipe-form-submit')));
  await tester.pumpAndSettle();
}

Future<void> _choose(WidgetTester tester, String fieldKey, String label) async {
  await tester.tap(find.byKey(Key(fieldKey)));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => AppTheme.googleFontsEnabled = false);

  testWidgets('judul kosong ditolak sebelum mengirim request', (tester) async {
    final server = await _openForm(tester);

    await _type(tester, 'recipe-form-title', '   ');
    await _type(tester, 'recipe-form-ingredients', 'telur');
    await _submit(tester);

    expect(find.text('Judul resep wajib diisi.'), findsOneWidget);
    expect(server.requestsTo('POST', _listPath), isEmpty);
  });

  testWidgets('bahan kosong ditolak sebelum mengirim request', (tester) async {
    final server = await _openForm(tester);

    await _type(tester, 'recipe-form-title', 'Sup');
    await _type(tester, 'recipe-form-ingredients', '  \n  ');
    await _submit(tester);

    expect(find.text('Isi minimal satu bahan.'), findsOneWidget);
    expect(server.requestsTo('POST', _listPath), isEmpty);
  });

  testWidgets('waktu masak harus 1-1440 menit', (tester) async {
    final server = await _openForm(tester);
    await _type(tester, 'recipe-form-title', 'Sup');
    await _type(tester, 'recipe-form-ingredients', 'ayam');

    await _type(tester, 'recipe-form-time', '0');
    await _submit(tester);
    expect(find.text('Isi angka 1-1440.'), findsOneWidget);

    await _type(tester, 'recipe-form-time', '1441');
    await _submit(tester);
    expect(find.text('Isi angka 1-1440.'), findsOneWidget);

    expect(server.requestsTo('POST', _listPath), isEmpty);
  });

  testWidgets(
    'tulis resep baru mengirim semua isian dan mengembalikan hasilnya',
    (tester) async {
      Recipe? saved;
      final server = await _openForm(
        tester,
        onResult: (recipe) => saved = recipe,
      );
      expect(find.text('Tulis resep'), findsOneWidget);
      expect(find.text('Simpan resep'), findsOneWidget);

      await _type(tester, 'recipe-form-title', '  Sup Ayam  ');
      await _type(tester, 'recipe-form-ingredients', 'ayam\n\nwortel\n');
      await _type(tester, 'recipe-form-instructions', 'Rebus semua.');
      await _type(tester, 'recipe-form-time', '20');
      await _choose(tester, 'recipe-form-diet', 'Vegan');
      await _type(tester, 'recipe-form-notes', 'tanpa garam');
      await tester.tap(find.byKey(const Key('recipe-form-public')));
      await tester.pumpAndSettle();
      await _submit(tester);

      expect(server.lastBody('POST', _listPath), {
        'title': 'Sup Ayam',
        'ingredients': 'ayam\nwortel',
        'instructions': 'Rebus semua.',
        'cook_time_minutes': 20,
        'diet': 'vegan',
        'notes': 'tanpa garam',
        'is_public': true,
      });
      expect(saved, isNotNull);
      expect(saved!.title, 'Sup Ayam');
      expect(saved!.isOwner, isTrue);
      expect(saved!.isPublic, isTrue);
      expect(find.text('Sup Ayam ditambahkan ke koleksi.'), findsOneWidget);
      // Form ditutup.
      expect(find.byKey(const Key('recipe-form-title')), findsNothing);
    },
  );

  testWidgets('resep kosongan hanya mengirim judul dan bahan', (tester) async {
    final server = await _openForm(tester);

    await _type(tester, 'recipe-form-title', 'Air putih');
    await _type(tester, 'recipe-form-ingredients', 'air');
    await _submit(tester);

    final body = server.lastBody('POST', _listPath);
    expect(body['diet'], '');
    expect(body['cook_time_minutes'], isNull);
    expect(body['is_public'], isFalse);
    expect(body['instructions'], '');
    expect(body['notes'], '');
  });

  testWidgets('ubah resep: form terisi dan PUT mempertahankan isian lain', (
    tester,
  ) async {
    Recipe? saved;
    final server = await _openForm(
      tester,
      editId: 1,
      onResult: (recipe) => saved = recipe,
    );

    expect(find.text('Ubah resep'), findsOneWidget);
    expect(find.text('Simpan perubahan'), findsOneWidget);
    expect(
      find.widgetWithText(TextFormField, 'Nasi Goreng Sisa Sayur'),
      findsOneWidget,
    );
    expect(find.widgetWithText(TextFormField, '15'), findsOneWidget);
    expect(
      find.widgetWithText(TextFormField, 'Pakai kecap manis'),
      findsOneWidget,
    );
    final diet = tester.widget<DropdownButtonFormField<RecipeDiet?>>(
      find.byKey(const Key('recipe-form-diet')),
    );
    expect(diet.initialValue, RecipeDiet.vegetarian);
    final isPublic = tester.widget<SwitchListTile>(
      find.byKey(const Key('recipe-form-public')),
    );
    expect(isPublic.value, isFalse);

    await _type(tester, 'recipe-form-title', 'Nasi Goreng Baru');
    await _submit(tester);

    final body = server.lastBody('PUT', '/api/recipes/1/');
    expect(body['title'], 'Nasi Goreng Baru');
    expect(body['ingredients'], '2 butir telur\nnasi\nbayam');
    expect(body['cook_time_minutes'], 15);
    expect(body['diet'], 'vegetarian');
    expect(body['notes'], 'Pakai kecap manis');
    expect(body['is_public'], isFalse);
    expect(server.requestsTo('POST', _listPath), isEmpty);
    expect(server.recipe(1)!['title'], 'Nasi Goreng Baru');
    expect(saved!.title, 'Nasi Goreng Baru');
    expect(find.text('Perubahan Nasi Goreng Baru disimpan.'), findsOneWidget);
  });

  testWidgets('error per field dari server tampil di field-nya', (
    tester,
  ) async {
    Recipe? saved;
    final server = await _openForm(
      tester,
      onResult: (recipe) => saved = recipe,
    );
    server.fieldErrors = {
      'title': ['Judul sudah dipakai.'],
      'cook_time_minutes': ['Waktu terlalu lama.'],
    };

    await _type(tester, 'recipe-form-title', 'Sup');
    await _type(tester, 'recipe-form-ingredients', 'ayam');
    await _submit(tester);

    expect(find.text('Judul sudah dipakai.'), findsOneWidget);
    expect(find.text('Waktu terlalu lama.'), findsOneWidget);
    expect(find.text('Periksa lagi isian yang ditandai.'), findsOneWidget);
    // Form tetap terbuka dan tombol bisa dipakai lagi.
    expect(find.byKey(const Key('recipe-form-title')), findsOneWidget);
    expect(saved, isNull);

    server.fieldErrors = null;
    await _submit(tester);
    expect(find.byKey(const Key('recipe-form-title')), findsNothing);
    expect(saved!.title, 'Sup');
  });

  testWidgets('error server menampilkan pesan dan form tetap terbuka', (
    tester,
  ) async {
    final server = await _openForm(tester);
    server.failures['POST $_listPath'] = 500;

    await _type(tester, 'recipe-form-title', 'Sup');
    await _type(tester, 'recipe-form-ingredients', 'ayam');
    await _submit(tester);

    expect(find.text('Terjadi kesalahan di server.'), findsOneWidget);
    expect(find.text('Periksa lagi isian yang ditandai.'), findsNothing);
    expect(find.byKey(const Key('recipe-form-title')), findsOneWidget);
    expect(server.recipeCount, 3);
  });
}