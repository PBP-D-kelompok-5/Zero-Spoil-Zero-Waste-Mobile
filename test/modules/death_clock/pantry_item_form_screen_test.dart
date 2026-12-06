import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/death_clock/models/dates.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/death_clock/models/pantry_item.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/death_clock/pantry_item_form_screen.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

import 'fake_server.dart';

const _itemsPath = '/api/death-clock/items/';

/// Halaman awal dengan tombol "buka" yang membuka form, supaya hasil `Navigator.pop` bisa dicek.
class _Launcher extends StatelessWidget {
  const _Launcher({required this.item, required this.onResult});

  final PantryItem? item;
  final ValueChanged<PantryItem?> onResult;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () async {
          final result = await Navigator.of(context).push<PantryItem>(
            MaterialPageRoute(builder: (_) => PantryItemFormScreen(item: item)),
          );
          onResult(result);
        },
        child: const Text('buka'),
      ),
    ),
  );
}

Future<FakeDeathClockServer> _openForm(
  WidgetTester tester, {
  int? editId,
  ValueChanged<PantryItem?>? onResult,
}) async {
  useTallScreen(tester);
  final server = FakeDeathClockServer();
  await server.api.login('evan', 'rahasia');
  final item = editId == null
      ? null
      : PantryItem.fromJson(server.item(editId)!);
  await tester.pumpWidget(
    testApp(server.api, _Launcher(item: item, onResult: onResult ?? (_) {})),
  );
  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
  return server;
}

Map<dynamic, dynamic> _lastBody(
  FakeDeathClockServer server,
  String method,
  String path,
) => jsonDecode(server.requestsTo(method, path).last.body) as Map;

Future<void> _choose(WidgetTester tester, String fieldKey, String label) async {
  await tester.tap(find.byKey(Key(fieldKey)));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => AppTheme.googleFontsEnabled = false);

  testWidgets('nama kosong ditolak sebelum mengirim request', (tester) async {
    final server = await _openForm(tester);

    await tester.enterText(find.byKey(const Key('dc-form-name')), '   ');
    await tester.tap(find.byKey(const Key('dc-form-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Nama bahan wajib diisi.'), findsOneWidget);
    expect(server.requestsTo('POST', _itemsPath), isEmpty);
  });

  testWidgets('jumlah harus 1-9999', (tester) async {
    final server = await _openForm(tester);

    await tester.enterText(find.byKey(const Key('dc-form-name')), 'Tahu');
    await tester.enterText(find.byKey(const Key('dc-form-quantity')), '0');
    await tester.tap(find.byKey(const Key('dc-form-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Isi angka 1-9999.'), findsOneWidget);
    expect(server.requestsTo('POST', _itemsPath), isEmpty);
  });

  testWidgets(
    'tambah bahan dengan pilihan dan tanggal kedaluwarsa dari kemasan',
    (tester) async {
      PantryItem? saved;
      final server = await _openForm(tester, onResult: (item) => saved = item);
      expect(find.text('Tambah bahan'), findsWidgets);

      await tester.enterText(
        find.byKey(const Key('dc-form-name')),
        'Ayam Fillet',
      );
      await tester.enterText(find.byKey(const Key('dc-form-quantity')), '3');
      await _choose(tester, 'dc-form-category', 'Daging & Protein');
      await _choose(tester, 'dc-form-unit', 'bungkus');
      await _choose(tester, 'dc-form-storage', 'Freezer');

      // Matikan perkiraan otomatis: date picker terbuka, pilih tanggal awal (beli + 7 hari).
      await tester.tap(find.byKey(const Key('dc-form-auto-expiry')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      final today = dateOnly(DateTime.now());
      final expiry = today.add(const Duration(days: 7));
      expect(find.byKey(const Key('dc-form-expiry-date')), findsOneWidget);
      expect(find.text(displayDate(expiry)), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('dc-form-notes')),
        'rak bawah',
      );
      await tester.tap(find.byKey(const Key('dc-form-submit')));
      await tester.pumpAndSettle();

      expect(_lastBody(server, 'POST', _itemsPath), {
        'name': 'Ayam Fillet',
        'category': 'MEAT',
        'quantity': 3,
        'unit': 'pack',
        'storage': 'FREEZER',
        'purchase_date': apiDate(today),
        'expiry_date': apiDate(expiry),
        'notes': 'rak bawah',
      });
      expect(saved?.name, 'Ayam Fillet');
      expect(saved?.expiryIsEstimate, isFalse);
      expect(
        find.text('Ayam Fillet ditambahkan ke inventaris.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('batal memilih tanggal tetap memakai perkiraan otomatis', (
    tester,
  ) async {
    await _openForm(tester);

    await tester.tap(find.byKey(const Key('dc-form-auto-expiry')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    final toggle = tester.widget<SwitchListTile>(
      find.byKey(const Key('dc-form-auto-expiry')),
    );
    expect(toggle.value, isTrue);
    expect(find.byKey(const Key('dc-form-expiry-date')), findsNothing);
  });

  testWidgets('error per field dari server tampil di field-nya', (
    tester,
  ) async {
    PantryItem? saved;
    final server = await _openForm(tester, onResult: (item) => saved = item);
    server.fieldErrors = {
      'notes': ['Pastikan bidang ini tidak memiliki lebih dari 200 karakter.'],
    };

    await tester.enterText(find.byKey(const Key('dc-form-name')), 'Tahu');
    await tester.tap(find.byKey(const Key('dc-form-submit')));
    await tester.pumpAndSettle();

    expect(
      find.text('Pastikan bidang ini tidak memiliki lebih dari 200 karakter.'),
      findsOneWidget,
    );
    expect(find.text('Periksa lagi isian yang ditandai.'), findsOneWidget);
    expect(
      find.byKey(const Key('dc-form-submit')),
      findsOneWidget,
    ); // masih di form
    expect(saved, isNull);

    // Setelah diperbaiki, simpan berhasil dan error hilang.
    server.fieldErrors = null;
    await tester.tap(find.byKey(const Key('dc-form-submit')));
    await tester.pumpAndSettle();
    expect(saved?.name, 'Tahu');
  });

  testWidgets('ubah bahan berperkiraan tetap mengirim kedaluwarsa kosong', (
    tester,
  ) async {
    final server = await _openForm(
      tester,
      editId: 3,
    ); // Beras, kedaluwarsa perkiraan

    expect(find.text('Ubah bahan'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Beras'), findsOneWidget);
    final toggle = tester.widget<SwitchListTile>(
      find.byKey(const Key('dc-form-auto-expiry')),
    );
    expect(toggle.value, isTrue);

    await _choose(tester, 'dc-form-storage', 'Kulkas');
    await tester.tap(find.byKey(const Key('dc-form-submit')));
    await tester.pumpAndSettle();

    final body = _lastBody(server, 'PUT', '${_itemsPath}3/');
    expect(body['storage'], 'FRIDGE');
    expect(body['expiry_date'], isNull);
    expect(body['quantity'], 5);
  });
}
