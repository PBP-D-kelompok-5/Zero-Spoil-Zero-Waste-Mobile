import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/death_clock/death_clock_screen.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/death_clock/models/dates.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

import 'fake_server.dart';
import 'fixtures.dart';

const _itemsPath = '/api/death-clock/items/';

/// Chip filter ada di baris yang bisa digeser ke samping. Chip yang jauh dari layar belum
/// dibuat oleh ListView, jadi baris digeser dari ujung kiri sampai chip-nya ada, lalu diketuk.
Future<void> _tapChip(WidgetTester tester, String code) async {
  final row = find.byKey(const Key('death-clock-chips'));
  final chip = find.byKey(Key('death-clock-chip-$code'), skipOffstage: false);
  await tester.drag(row, const Offset(2000, 0));
  await tester.pumpAndSettle();
  for (var i = 0; i < 10 && chip.evaluate().isEmpty; i++) {
    await tester.drag(row, const Offset(-150, 0));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(chip);
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

Future<FakeDeathClockServer> _openList(
  WidgetTester tester, {
  List<Map<String, dynamic>>? items,
}) async {
  useTallScreen(tester);
  final server = FakeDeathClockServer(items: items);
  await server.api.login('evan', 'rahasia');
  await tester.pumpWidget(testApp(server.api, const DeathClockScreen()));
  await tester.pumpAndSettle();
  return server;
}

void main() {
  setUpAll(() => AppTheme.googleFontsEnabled = false);

  testWidgets('tamu diminta masuk dan tidak memanggil API', (tester) async {
    final server = FakeDeathClockServer();
    await tester.pumpWidget(testApp(server.api, const DeathClockScreen()));
    await tester.pumpAndSettle();

    expect(find.textContaining('Masuk dulu'), findsOneWidget);
    expect(find.byKey(const Key('death-clock-add')), findsNothing);
    expect(server.requests, isEmpty);
  });

  testWidgets(
    'menampilkan bahan aktif, angka per status, filter, dan pencarian',
    (tester) async {
      final server = await _openList(tester);

      // Default: bahan aktif saja (Kaldu Ayam sudah diolah, jadi tidak tampil).
      expect(find.text('Tahu Putih'), findsOneWidget);
      expect(find.text('Susu UHT'), findsOneWidget);
      expect(find.text('Beras'), findsOneWidget);
      expect(find.text('Kaldu Ayam'), findsNothing);
      expect(find.text('Lewat 1 hari'), findsOneWidget);
      expect(find.text('60 hari lagi (perkiraan)'), findsOneWidget);

      // Angka dari GET summary/. Chip lain baru dibuat setelah baris chip digeser.
      expect(find.text('Semua aktif · 3'), findsOneWidget);

      await _tapChip(tester, 'CRITICAL');
      expect(find.text('Critical · 1'), findsOneWidget);
      expect(
        server.requestsTo('GET', _itemsPath).last.url.queryParameters['status'],
        'CRITICAL',
      );
      expect(find.text('Susu UHT'), findsOneWidget);
      expect(find.text('Tahu Putih'), findsNothing);

      await _tapChip(tester, 'RESURRECTED');
      expect(find.text('Resurrected · 1'), findsOneWidget);
      expect(find.text('Kaldu Ayam'), findsOneWidget);
      expect(find.text('Sudah diolah'), findsOneWidget);

      await _tapChip(tester, 'ALL');
      await tester.enterText(
        find.byKey(const Key('death-clock-search')),
        'beras',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(
        server.requestsTo('GET', _itemsPath).last.url.queryParameters['q'],
        'beras',
      );
      expect(find.text('Beras'), findsOneWidget);
      expect(find.text('Susu UHT'), findsNothing);
    },
  );

  testWidgets('error server menampilkan pesan dan tombol coba lagi', (
    tester,
  ) async {
    useTallScreen(tester);
    final server = FakeDeathClockServer()..failures['GET $_itemsPath'] = 500;
    await server.api.login('evan', 'rahasia');
    await tester.pumpWidget(testApp(server.api, const DeathClockScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Terjadi kesalahan di server.'), findsOneWidget);

    server.failures.clear();
    await tester.tap(find.byKey(const Key('death-clock-retry')));
    await tester.pumpAndSettle();
    expect(find.text('Tahu Putih'), findsOneWidget);
  });

  testWidgets('tombol tambah membuka form, lalu bahan baru muncul di daftar', (
    tester,
  ) async {
    final server = await _openList(tester);

    await tester.tap(find.byKey(const Key('death-clock-add')));
    await tester.pumpAndSettle();
    expect(find.text('Tambah bahan'), findsWidgets);

    await tester.enterText(find.byKey(const Key('dc-form-name')), '  Tempe  ');
    await tester.tap(find.byKey(const Key('dc-form-submit')));
    await tester.pumpAndSettle();

    final body =
        jsonDecode(server.requestsTo('POST', _itemsPath).single.body) as Map;
    expect(body['name'], 'Tempe');
    expect(body['category'], 'OTHER');
    expect(body['quantity'], 1);
    expect(body['purchase_date'], apiDate(DateTime.now()));
    expect(body['expiry_date'], isNull);

    expect(
      find.byKey(const Key('dc-form-name')),
      findsNothing,
    ); // kembali ke daftar
    expect(find.text('Tempe'), findsOneWidget);
    expect(find.text('7 hari lagi (perkiraan)'), findsOneWidget);
    expect(find.text('Tempe ditambahkan ke inventaris.'), findsOneWidget);
    expect(find.text('Semua aktif · 4'), findsOneWidget);
  });

  testWidgets('inventaris kosong bisa diisi data contoh', (tester) async {
    final server = await _openList(tester, items: []);
    expect(find.textContaining('Inventarismu masih kosong'), findsOneWidget);

    await tester.tap(find.byKey(const Key('death-clock-seed')));
    await tester.pumpAndSettle();

    expect(server.itemCount, 50);
    expect(
      find.text('50 bahan contoh ditambahkan. Silakan dicoba!'),
      findsOneWidget,
    );
    expect(find.text('Contoh 1'), findsOneWidget);
    expect(find.text('Semua aktif · 50'), findsOneWidget);
    expect(find.byKey(const Key('death-clock-seed')), findsNothing);
  });

  testWidgets('tanpa bahan aktif tidak menawarkan data contoh', (tester) async {
    final resurrectedOnly = (jsonDecode(pantryItemsJson) as List)
        .cast<Map<String, dynamic>>()
        .where((item) => item['status'] == 'RESURRECTED')
        .toList();
    await _openList(tester, items: resurrectedOnly);

    expect(find.textContaining('Tidak ada bahan aktif'), findsOneWidget);
    expect(find.byKey(const Key('death-clock-seed')), findsNothing);
  });

  testWidgets(
    'ketuk kartu membuka detail, hapus dengan konfirmasi, lalu daftar dimuat ulang',
    (tester) async {
      final server = await _openList(tester);

      await tester.tap(find.text('Susu UHT'));
      await tester.pumpAndSettle();
      expect(find.text('Detail bahan'), findsOneWidget);

      // Batal: tidak ada yang dihapus.
      await tester.tap(find.byKey(const Key('dc-detail-delete')));
      await tester.pumpAndSettle();
      expect(find.text('Hapus bahan?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('dc-delete-cancel')));
      await tester.pumpAndSettle();
      expect(server.requestsTo('DELETE', '${_itemsPath}2/'), isEmpty);

      await tester.tap(find.byKey(const Key('dc-detail-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dc-delete-confirm')));
      await tester.pumpAndSettle();

      expect(server.item(2), isNull);
      expect(find.text('Detail bahan'), findsNothing);
      expect(find.text('Susu UHT'), findsNothing);
      expect(find.text('Susu UHT dihapus dari inventaris.'), findsOneWidget);
      expect(find.text('Semua aktif · 2'), findsOneWidget);
    },
  );
}
