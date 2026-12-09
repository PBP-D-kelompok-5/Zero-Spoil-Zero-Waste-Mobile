import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zero_spoil_zero_waste_mobile/core/api_client.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/graveyard/graveyard_form_screen.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/graveyard/models/barcode_product.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/graveyard/models/graveyard_item.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/graveyard/openfoodfacts_service.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

void main() {
  setUpAll(() => AppTheme.googleFontsEnabled = false);

  setUp(() {
    OpenFoodFactsService.clearMemoryCache();
    SharedPreferences.setMockInitialValues({});
  });

  group('BarcodeProduct helpers', () {
    test('parseWeightAndUnit mengonversi berbagai format berat & satuan dengan benar', () {
      expect(
        parseWeightAndUnit(
          productQuantity: 250,
          productQuantityUnit: 'ml',
          rawQuantity: '250 ml',
        ),
        (weightG: 250.0, unit: 'pack'),
      );
      expect(
        parseWeightAndUnit(
          productQuantity: 1,
          productQuantityUnit: 'L',
          rawQuantity: '1 L',
        ),
        (weightG: 1000.0, unit: 'l'),
      );
      expect(
        parseWeightAndUnit(rawQuantity: '1.5 kg'),
        (weightG: 1500.0, unit: 'pack'),
      );
      expect(
        parseWeightAndUnit(rawQuantity: '2 kg'),
        (weightG: 2000.0, unit: 'kg'),
      );
      expect(
        parseWeightAndUnit(rawQuantity: '6 x 125 ml'),
        (weightG: 750.0, unit: 'pack'),
      );
      expect(
        parseWeightAndUnit(rawQuantity: 'tanpa ukuran'),
        (weightG: 0.0, unit: 'pack'),
      );
    });

    test('mapOpenFoodFactsCategory memetakan 5 kategori Graveyard', () {
      expect(mapOpenFoodFactsCategory(['en:milks', 'en:dairies']), 'DAIRY');
      expect(mapOpenFoodFactsCategory(['en:poultry', 'en:chicken-breasts']), 'MEAT');
      expect(mapOpenFoodFactsCategory(['en:fresh-vegetables', 'en:spinach']), 'VEG');
      expect(mapOpenFoodFactsCategory(['en:breads', 'en:sliced-breads']), 'GRAIN');
      expect(mapOpenFoodFactsCategory(['en:condiments', 'en:sauces']), 'OTHER');
    });

    test('buildProductName menggabungkan merek tanpa duplikasi dan membatasi 120 karakter', () {
      expect(
        buildProductName(
          productNameId: 'Susu UHT Full Cream',
          productName: 'Full Cream Milk',
          brands: 'Ultra Milk, Ultrajaya',
        ),
        'Ultra Milk Susu UHT Full Cream',
      );
      expect(
        buildProductName(
          productName: 'Ultra Milk Chocolate',
          brands: 'Ultra Milk',
        ),
        'Ultra Milk Chocolate',
      );
      final longName = 'A' * 150;
      expect(buildProductName(productName: longName).length, 120);
    });
  });

  group('OpenFoodFactsService', () {
    test('menolak barcode tidak valid tanpa memanggil jaringan', () async {
      var hits = 0;
      final service = OpenFoodFactsService(
        httpClient: MockClient((_) async {
          hits++;
          return http.Response('{}', 200);
        }),
      );

      final result = await service.lookupBarcode('123');
      expect(result.status, BarcodeLookupStatus.invalidBarcode);
      expect(hits, 0);
    });

    test('mengambil produk valid, mem-parsing data, lalu membaca dari cache lokal', () async {
      var hits = 0;
      final client = MockClient((request) async {
        hits++;
        expect(request.url.path, '/api/v2/product/8998009010224.json');
        return http.Response(
          jsonEncode({
            'status': 1,
            'product': {
              'product_name': 'UHT Milk Cokelat',
              'product_name_id': 'Susu UHT Cokelat',
              'brands': 'Ultra Milk',
              'quantity': '1 L',
              'product_quantity': 1,
              'product_quantity_unit': 'l',
              'categories_tags': ['en:dairies', 'en:milks'],
            },
          }),
          200,
        );
      });

      final service = OpenFoodFactsService(httpClient: client);
      final first = await service.lookupBarcode('8998009010224');
      expect(first.isFound, isTrue);
      expect(first.product!.name, 'Ultra Milk Susu UHT Cokelat');
      expect(first.product!.category, 'DAIRY');
      expect(first.product!.weightG, 1000.0);
      expect(first.product!.unit, 'l');
      expect(first.product!.fromCache, isFalse);
      expect(hits, 1);

      // Panggilan kedua dari instance baru (memory cache dikosongkan) harus hit SharedPreferences!
      OpenFoodFactsService.clearMemoryCache();
      final serviceAfterRestart = OpenFoodFactsService(httpClient: client);
      final second = await serviceAfterRestart.lookupBarcode('8998009010224');
      expect(second.isFound, isTrue);
      expect(second.product!.fromCache, isTrue);
      expect(second.product!.name, 'Ultra Milk Susu UHT Cokelat');
      expect(hits, 1);
    });

    test('menangani respons 404, status 0, dan error jaringan dengan aman', () async {
      final notFoundService = OpenFoodFactsService(
        httpClient: MockClient((_) async => http.Response('{"status":0}', 404)),
      );
      final notFound = await notFoundService.lookupBarcode('8990000000001');
      expect(notFound.status, BarcodeLookupStatus.notFound);
      expect(notFound.message, contains('belum terdaftar'));

      final offlineService = OpenFoodFactsService(
        httpClient: MockClient((_) async => throw const SocketException('Offline')),
      );
      final offline = await offlineService.lookupBarcode('8990000000002');
      expect(offline.status, BarcodeLookupStatus.networkError);

      final timeoutService = OpenFoodFactsService(
        httpClient: MockClient((_) async => throw TimeoutException('Timeout')),
      );
      final timedOut = await timeoutService.lookupBarcode('8990000000003');
      expect(timedOut.status, BarcodeLookupStatus.networkError);
    });
  });

  group('GraveyardFormScreen + Barcode Scan', () {
    testWidgets('mengisi otomatis form saat scan berhasil di mode Create dan Edit',
        (tester) async {
      Map<String, dynamic>? postedBody;
      final api = ApiClient(
        baseUrl: 'https://pws.example',
        httpClient: MockClient((request) async {
          if (request.url.path == '/api/auth/login/') {
            return http.Response(
              jsonEncode({
                'status': true,
                'user': {'id': 1, 'username': 'adam'},
                'csrf_token': 'tok',
              }),
              200,
            );
          }
          if (request.url.path == '/api/graveyard/items/' &&
              request.method == 'POST') {
            postedBody = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'id': 10,
                ...postedBody!,
                'category_label': 'Produk Olahan Susu',
                'reason_label': 'Sudah melewati tanggal kedaluwarsa',
                'unit_label': 'liter',
                'effective_weight_kg': 1.0,
                'estimated_carbon_kg': 8.0,
              }),
              201,
            );
          }
          if (request.url.path == '/api/graveyard/items/5/' &&
              request.method == 'PUT') {
            postedBody = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'id': 5,
                ...postedBody!,
                'category_label': 'Biji-bijian & Makanan Kering',
                'reason_label': 'Sudah melewati tanggal kedaluwarsa',
                'unit_label': 'bungkus',
                'effective_weight_kg': 0.25,
                'estimated_carbon_kg': 0.63,
              }),
              200,
            );
          }
          return http.Response('{}', 404);
        }),
      );
      await api.login('adam', 'pw');

      // 1. Mode Create (push route supaya Navigator.pop(saved) kembali ke host)
      GraveyardItem? returnedItem;
      await tester.pumpWidget(
        ChangeNotifierProvider<ApiClient>.value(
          value: api,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  key: const Key('open-create'),
                  onPressed: () async {
                    returnedItem = await Navigator.of(context).push<GraveyardItem>(
                      MaterialPageRoute<GraveyardItem>(
                        builder: (_) => GraveyardFormScreen(
                          onScanBarcode: (_) async => const BarcodeLookupResult(
                            status: BarcodeLookupStatus.found,
                            barcode: '8998009010224',
                            product: BarcodeProduct(
                              barcode: '8998009010224',
                              name: 'Ultra Milk Cokelat',
                              category: 'DAIRY',
                              weightG: 1000,
                              unit: 'l',
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  child: const Text('Buka Create'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-create')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('graveyard-form-scan-barcode')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('graveyard-barcode-banner')), findsOneWidget);
      expect(find.text('Produk Olahan Susu'), findsOneWidget);
      expect(find.text('liter'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('graveyard-form-submit')));
      await tester.tap(find.byKey(const Key('graveyard-form-submit')));
      await tester.pumpAndSettle();

      expect(postedBody?['name'], 'Ultra Milk Cokelat');
      expect(postedBody?['category'], 'DAIRY');
      expect(postedBody?['unit'], 'l');
      expect(postedBody?['weight_g'], 1000.0);
      expect(returnedItem?.name, 'Ultra Milk Cokelat');

      // 2. Mode Edit juga memiliki tombol scan barcode dan dapat memperbarui data.
      final existing = GraveyardItem.fromJson({
        'id': 5,
        'name': 'Produk Lama',
        'category': 'OTHER',
        'category_label': 'Lainnya',
        'reason': 'EXPIRED',
        'reason_label': 'Sudah melewati tanggal kedaluwarsa',
        'notes': '',
        'expiry_date': null,
        'disposed_at': '2026-12-05',
        'quantity': 1,
        'unit': 'pcs',
        'unit_label': 'buah',
        'weight_g': 100.0,
        'effective_weight_kg': 0.1,
        'estimated_loss': 5000.0,
        'estimated_carbon_kg': 0.3,
      });

      postedBody = null;
      returnedItem = null;
      await tester.pumpWidget(
        ChangeNotifierProvider<ApiClient>.value(
          value: api,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  key: const Key('open-edit'),
                  onPressed: () async {
                    returnedItem = await Navigator.of(context).push<GraveyardItem>(
                      MaterialPageRoute<GraveyardItem>(
                        builder: (_) => GraveyardFormScreen(
                          item: existing,
                          onScanBarcode: (_) async => const BarcodeLookupResult(
                            status: BarcodeLookupStatus.found,
                            barcode: '8991112223334',
                            product: BarcodeProduct(
                              barcode: '8991112223334',
                              name: 'Sari Roti Tawar',
                              category: 'GRAIN',
                              weightG: 250,
                              unit: 'pack',
                              fromCache: true,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  child: const Text('Buka Edit'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-edit')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('graveyard-form-scan-barcode')));
      await tester.pumpAndSettle();

      expect(find.text('Cache Lokal'), findsOneWidget);
      expect(find.text('Biji-bijian & Makanan Kering'), findsOneWidget);
      expect(find.text('bungkus'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('graveyard-form-submit')));
      await tester.tap(find.byKey(const Key('graveyard-form-submit')));
      await tester.pumpAndSettle();

      expect(postedBody?['name'], 'Sari Roti Tawar');
      expect(postedBody?['category'], 'GRAIN');
      expect(postedBody?['unit'], 'pack');
      expect(postedBody?['weight_g'], 250.0);
      expect(returnedItem?.name, 'Sari Roti Tawar');
    });
  });
}
