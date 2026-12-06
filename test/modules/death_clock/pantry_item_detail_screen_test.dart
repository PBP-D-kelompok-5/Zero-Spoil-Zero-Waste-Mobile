import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/death_clock/models/pantry_item.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/death_clock/pantry_item_detail_screen.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

import 'fake_server.dart';

const _quantityPath = '/api/death-clock/items/2/quantity/';

/// Buka detail Susu UHT (id 2, 2 liter, Critical) dari data server palsu.
Future<FakeDeathClockServer> _openDetail(WidgetTester tester) async {
  useTallScreen(tester);
  final server = FakeDeathClockServer();
  await server.api.login('evan', 'rahasia');
  final item = PantryItem.fromJson(server.item(2)!);
  await tester.pumpWidget(
    testApp(server.api, PantryItemDetailScreen(item: item)),
  );
  await tester.pumpAndSettle();
  return server;
}

String _quantityText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('dc-qty-value'))).data!;

Finder _resurrectButton(String label) => find.descendant(
  of: find.byKey(const Key('dc-detail-resurrect')),
  matching: find.text(label),
);

void main() {
  setUpAll(() => AppTheme.googleFontsEnabled = false);

  testWidgets('menampilkan informasi bahan', (tester) async {
    await _openDetail(tester);

    expect(find.text('Susu UHT'), findsOneWidget);
    expect(find.text('CRITICAL'), findsOneWidget);
    expect(find.text('Olah dalam 3 hari'), findsOneWidget);
    expect(find.text('2 hari lagi'), findsOneWidget);
    expect(find.text('Produk Olahan Susu'), findsOneWidget);
    expect(find.text('13 Nov 2026'), findsOneWidget);
    expect(find.text('19 Nov 2026'), findsOneWidget);
    expect(find.text('Buka segel kemarin'), findsOneWidget);
    expect(_quantityText(tester), '2 liter');
  });

  testWidgets('jumlah berubah seketika dan request dikirim satu per satu', (
    tester,
  ) async {
    final server = await _openDetail(tester);
    server.holdQuantity = Completer<void>();

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('dc-qty-plus')));
      await tester.pump();
    }
    // Tampilan sudah 5, padahal server baru menerima satu request yang masih ditahan.
    expect(_quantityText(tester), '5 liter');
    expect(server.requestsTo('POST', _quantityPath), hasLength(1));
    expect(server.quantityInFlight, 1);

    server.holdQuantity!.complete();
    await tester.pumpAndSettle();

    final deltas = server
        .requestsTo('POST', _quantityPath)
        .map((request) => (jsonDecode(request.body) as Map)['delta'])
        .toList();
    expect(deltas, [1, 1, 1]);
    expect(server.item(2)!['quantity'], 5);
    expect(_quantityText(tester), '5 liter');

    await tester.tap(find.byKey(const Key('dc-qty-minus')));
    await tester.pumpAndSettle();
    expect(server.item(2)!['quantity'], 4);
    expect(_quantityText(tester), '4 liter');
  });

  testWidgets('jumlah dikembalikan ke data server bila request gagal', (
    tester,
  ) async {
    final server = await _openDetail(tester);
    server.failures['POST $_quantityPath'] = 429;
    server.holdQuantity = Completer<void>();

    await tester.tap(find.byKey(const Key('dc-qty-plus')));
    await tester.pump();
    expect(
      _quantityText(tester),
      '3 liter',
    ); // tampil dulu, server belum menjawab

    server.holdQuantity!.complete();
    await tester.pumpAndSettle();
    expect(_quantityText(tester), '2 liter');
    expect(
      find.text('Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.'),
      findsOneWidget,
    );
    expect(server.item(2)!['quantity'], 2);
  });

  testWidgets('tombol minus mati di jumlah 1', (tester) async {
    useTallScreen(tester);
    final server = FakeDeathClockServer();
    await server.api.login('evan', 'rahasia');
    final kaldu = PantryItem.fromJson(server.item(4)!); // 1 buah
    await tester.pumpWidget(
      testApp(server.api, PantryItemDetailScreen(item: kaldu)),
    );
    await tester.pumpAndSettle();

    final minus = tester.widget<IconButton>(
      find.byKey(const Key('dc-qty-minus')),
    );
    expect(minus.onPressed, isNull);
  });

  testWidgets('sudah diolah, lalu dikembalikan ke inventaris', (tester) async {
    final server = await _openDetail(tester);

    await tester.tap(find.byKey(const Key('dc-detail-resurrect')));
    await tester.pumpAndSettle();
    expect(
      server.requestsTo('POST', '/api/death-clock/items/2/resurrect/'),
      hasLength(1),
    );
    expect(server.item(2)!['resurrected_at'], isNotNull);
    expect(find.text('RESURRECTED'), findsOneWidget);
    expect(find.text('Diolah pada'), findsOneWidget);
    expect(_resurrectButton('Kembalikan ke inventaris'), findsOneWidget);
    expect(
      find.text('Susu UHT sudah diolah. Satu bahan selamat!'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('dc-detail-resurrect')));
    await tester.pumpAndSettle();
    expect(
      server.requestsTo('POST', '/api/death-clock/items/2/revive/'),
      hasLength(1),
    );
    expect(server.item(2)!['resurrected_at'], isNull);
    expect(find.text('RESURRECTED'), findsNothing);
    expect(_resurrectButton('Sudah diolah'), findsOneWidget);
    expect(find.text('Susu UHT kembali ke inventaris.'), findsOneWidget);
  });

  testWidgets('ubah bahan lewat form, lalu detail menampilkan data baru', (
    tester,
  ) async {
    final server = await _openDetail(tester);

    await tester.tap(find.byKey(const Key('dc-detail-edit')));
    await tester.pumpAndSettle();
    expect(find.text('Ubah bahan'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Susu UHT'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('dc-form-name')), 'Susu Kotak');
    await tester.tap(find.byKey(const Key('dc-form-submit')));
    await tester.pumpAndSettle();

    final body = jsonDecode(
      server.requestsTo('PUT', '/api/death-clock/items/2/').single.body,
    ) as Map;
    expect(body, {
      'name': 'Susu Kotak',
      'category': 'DAIRY',
      'quantity': 2,
      'unit': 'l',
      'storage': 'FRIDGE',
      'purchase_date': '2026-11-13',
      'expiry_date': '2026-11-19', // tanggal label kemasan tetap dikirim
      'notes': 'Buka segel kemarin',
    });
    expect(find.text('Detail bahan'), findsOneWidget);
    expect(find.byKey(const Key('dc-detail-name')), findsOneWidget);
    expect(find.text('Susu Kotak'), findsOneWidget);
    expect(find.text('Perubahan Susu Kotak disimpan.'), findsOneWidget);
  });
}
