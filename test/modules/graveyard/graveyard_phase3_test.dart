import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:zero_spoil_zero_waste_mobile/core/api_client.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/death_clock/models/pantry_item.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/death_clock/pantry_item_detail_screen.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/graveyard/graveyard_screen.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/graveyard/models/graveyard_analytics.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/graveyard/widgets/haunting_wrapped_carousel.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

Map<String, dynamic> _graveyardItem({
  required int id,
  required String name,
  String category = 'DAIRY',
  String categoryLabel = 'Produk Olahan Susu',
  String reason = 'EXPIRED',
  String reasonLabel = 'Sudah melewati tanggal kedaluwarsa',
  double estimatedLoss = 18000,
}) =>
    {
      'id': id,
      'name': name,
      'category': category,
      'category_label': categoryLabel,
      'reason': reason,
      'reason_label': reasonLabel,
      'notes': 'Catatan $name',
      'expiry_date': '2026-12-01',
      'disposed_at': '2026-12-05',
      'quantity': 1,
      'unit': 'pcs',
      'unit_label': 'buah',
      'weight_g': 250.0,
      'effective_weight_kg': 0.25,
      'estimated_loss': estimatedLoss,
      'estimated_carbon_kg': 2.0,
      'created_at': '2026-12-05T10:00:00+07:00',
      'updated_at': '2026-12-05T10:00:00+07:00',
    };

Map<String, dynamic> _analyticsPayload() => {
      'analytics': {
        'total_this_month': 2,
        'loss_this_month': 43000.0,
        'weight_this_month_kg': 0.5,
        'top_category': {
          'code': 'DAIRY',
          'label': 'Produk Olahan Susu',
          'count': 2,
        },
        'top_reason': {
          'code': 'EXPIRED',
          'label': 'Kedaluwarsa',
          'count': 2,
        },
        'total_items': 3,
        'total_loss': 68000.0,
        'total_weight_kg': 1.25,
        'total_carbon_kg': 9.5,
        'month_name': 'Desember 2026',
        'category_breakdown': [
          {'code': 'DAIRY', 'label': 'Produk Olahan Susu', 'count': 2},
          {'code': 'VEG', 'label': 'Sayur & Buah', 'count': 1},
        ],
      },
      'wrapped': const [],
    };

PantryItem _pantryItem({bool resurrected = false}) => PantryItem.fromJson({
      'id': 42,
      'name': 'Bayam Segar',
      'category': 'VEG',
      'category_label': 'Sayur & Buah',
      'quantity': 2,
      'unit': 'ikat',
      'unit_label': 'ikat',
      'storage': 'FRIDGE',
      'storage_label': 'Kulkas',
      'purchase_date': '2026-12-01',
      'expiry_date': '2026-12-05',
      'expiry_is_estimate': false,
      'days_left': -2,
      'countdown_label': 'Lewat 2 hari',
      'status': resurrected ? 'RESURRECTED' : 'FLATLINING',
      'status_label': resurrected ? 'RESURRECTED' : 'FLATLINING',
      'life_percent': 0,
      'notes': 'Di laci bawah kulkas',
      'is_resurrected': resurrected,
      'resurrected_at': resurrected ? '2026-12-06T10:00:00+07:00' : null,
    });

void main() {
  setUpAll(() => AppTheme.googleFontsEnabled = false);

  testWidgets(
      'debounced search menunggu 300ms, filter alasan bekerja, dan analitik server tetap tampil',
      (tester) async {
    final requests = <Uri>[];
    final allItems = [
      _graveyardItem(id: 1, name: 'Susu UHT', reason: 'EXPIRED'),
      _graveyardItem(
        id: 2,
        name: 'Tempe Berjamur',
        category: 'MEAT',
        categoryLabel: 'Daging & Protein',
        reason: 'MOLD',
        reasonLabel: 'Berjamur / terkontaminasi',
        estimatedLoss: 8000,
      ),
    ];

    final api = ApiClient(
      baseUrl: 'https://pws.example',
      httpClient: MockClient((request) async {
        requests.add(request.url);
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
        if (request.url.path == '/api/graveyard/analytics/') {
          return http.Response(jsonEncode(_analyticsPayload()), 200);
        }
        if (request.url.path == '/api/graveyard/items/') {
          final q = request.url.queryParameters['q']?.toLowerCase();
          final reason = request.url.queryParameters['reason'];
          final filtered = allItems.where((item) {
            if (reason != null && reason.isNotEmpty && item['reason'] != reason) {
              return false;
            }
            if (q != null &&
                q.isNotEmpty &&
                !(item['name'] as String).toLowerCase().contains(q)) {
              return false;
            }
            return true;
          }).toList();
          return http.Response(jsonEncode(filtered), 200);
        }
        return http.Response('{}', 404);
      }),
    );
    await api.login('adam', 'pw');

    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const GraveyardScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Analitik server dan breakdown kategori tampil.
    expect(find.text('BULAN INI (DESEMBER 2026)'), findsOneWidget);
    expect(find.text('Rp 68.000'), findsOneWidget);
    expect(find.byKey(const Key('graveyard-category-breakdown')), findsOneWidget);

    final initialCount = requests.length;

    // Ketik di search: sebelum 300ms belum memanggil API.
    await tester.enterText(find.byKey(const Key('graveyard-search')), 'tempe');
    await tester.pump(const Duration(milliseconds: 100));
    expect(requests.length, initialCount);

    // Setelah melewati 300ms, request dengan ?q=tempe terkirim.
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['q'], 'tempe');
    expect(find.text('Tempe Berjamur'), findsOneWidget);
    expect(find.text('Susu UHT'), findsNothing);

    // Metrik server tetap menampilkan total seluruh pengguna meskipun list difilter.
    expect(find.text('Rp 68.000'), findsOneWidget);

    // Reset search dulu lalu uji Filter Lanjutan (alasan MOLD).
    await tester.tap(find.byKey(const Key('graveyard-reset-filter')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('graveyard-filter-button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('graveyard-filter-reason')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berjamur / terkontaminasi').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('graveyard-filter-sheet-apply')));
    await tester.pumpAndSettle();

    expect(requests.last.queryParameters['reason'], 'MOLD');
    expect(find.byKey(const Key('graveyard-active-reason-chip')), findsOneWidget);
    expect(find.text('Tempe Berjamur'), findsOneWidget);
    expect(find.text('Susu UHT'), findsNothing);

    // Hapus chip filter aktif -> seluruh item kembali muncul.
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('graveyard-active-reason-chip')),
        matching: find.byIcon(Icons.close),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Susu UHT'), findsOneWidget);
  });

  testWidgets(
      'HauntingWrappedCarousel mendukung navigasi slide, Jeda/Lanjut, dan tahan untuk jeda',
      (tester) async {
    const slides = [
      WrappedSlide(
        tag: 'ESKALASI KUTUKAN',
        headline: 'Kuburan yang Semakin Penuh',
        detail: 'Bulan ini kamu membuang lebih banyak bahan.',
        tone: 'blood',
        statValue: '+2 Lebih Banyak',
        statLabel: 'Total 4 bahan',
        author: 'Neraca Penyesalan',
      ),
      WrappedSlide(
        tag: 'BISIKAN ARWAH PANGAN',
        headline: '"Seharusnya aku menjadi sarapanmu."',
        detail: 'Bahan: Telur Ayam',
        tone: 'frost',
        statValue: 'Telur Ayam',
        statLabel: 'Arwah yang menghantui',
        author: 'Arwah Telur',
        isQuote: true,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: HauntingWrappedCarousel(slides: slides),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Kuburan yang Semakin Penuh'), findsOneWidget);
    expect(find.text('01 / 02'), findsOneWidget);
    expect(find.text('Jeda'), findsOneWidget);

    // Navigasi slide berikutnya.
    await tester.tap(find.byKey(const Key('wrapped-next-btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.text('02 / 02'), findsOneWidget);
    expect(find.text('"Seharusnya aku menjadi sarapanmu."'), findsOneWidget);

    // Kembali ke slide sebelumnya.
    await tester.tap(find.byKey(const Key('wrapped-prev-btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.text('01 / 02'), findsOneWidget);

    // Tombol Jeda / Lanjut.
    await tester.tap(find.byKey(const Key('wrapped-toggle-pause')));
    await tester.pump();
    expect(find.text('Lanjut'), findsOneWidget);
    await tester.tap(find.byKey(const Key('wrapped-toggle-pause')));
    await tester.pump();
    expect(find.text('Jeda'), findsOneWidget);

    // Long-press menjeda carousel sampai dilepas.
    final center = tester.getCenter(
      find.byKey(const Key('haunting-wrapped-container')),
    );
    final gesture = await tester.startGesture(center);
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    expect(find.text('Ditahan · Lepas untuk lanjut'), findsOneWidget);
    await gesture.up();
    await tester.pump();
    expect(find.text('Geser atau tahan untuk jeda'), findsOneWidget);
  });

  testWidgets('layout tablet (>=600px) merender grid 2 kolom tanpa overflow',
      (tester) async {
    // Tinggi cukup untuk hero, ringkasan, dan filter di atas daftar.
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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
        if (request.url.path == '/api/graveyard/items/') {
          return http.Response(
            jsonEncode([
              _graveyardItem(id: 1, name: 'Susu UHT'),
              _graveyardItem(id: 2, name: 'Bayam Hijau', category: 'VEG'),
              _graveyardItem(id: 3, name: 'Roti Tawar', category: 'GRAIN'),
            ]),
            200,
          );
        }
        if (request.url.path == '/api/graveyard/analytics/') {
          return http.Response(jsonEncode(_analyticsPayload()), 200);
        }
        return http.Response('{}', 404);
      }),
    );
    await api.login('adam', 'pw');

    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const GraveyardScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('graveyard-tablet-grid')), findsOneWidget);
    expect(find.text('Susu UHT'), findsOneWidget);
    expect(find.text('Bayam Hijau'), findsOneWidget);
    expect(find.text('Roti Tawar'), findsOneWidget);
  });

  testWidgets(
      'integrasi Death Clock -> Graveyard tampil untuk item aktif, tersembunyi untuk Resurrected, dan memindahkan item',
      (tester) async {
    String? postedPath;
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
        if (request.url.path == '/api/graveyard/move/42/' &&
            request.method == 'POST') {
          postedPath = request.url.path;
          postedBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode(
              _graveyardItem(
                id: 99,
                name: 'Bayam Segar',
                category: 'VEG',
                reason: postedBody!['reason'] as String,
                estimatedLoss:
                    (postedBody!['estimated_loss'] as num).toDouble(),
              ),
            ),
            201,
          );
        }
        return http.Response('{}', 404);
      }),
    );
    await api.login('adam', 'pw');

    // 1. Item Resurrected tidak memiliki tombol Buang ke Graveyard.
    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: PantryItemDetailScreen(item: _pantryItem(resurrected: true)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dc-detail-graveyard')), findsNothing);

    // 2. Item aktif memiliki tombol Buang ke Graveyard dan alur move berhasil.
    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  key: const Key('open-pantry-detail'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          PantryItemDetailScreen(item: _pantryItem()),
                    ),
                  ),
                  child: const Text('Buka Detail'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('open-pantry-detail')));
    await tester.pumpAndSettle();

    final buryBtn = find.byKey(const Key('dc-detail-graveyard'));
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.ensureVisible(buryBtn);
    await tester.pumpAndSettle();
    await tester.tap(buryBtn);
    await tester.pumpAndSettle();

    // Notes dari Death Clock terisi otomatis.
    expect(find.text('Kuburkan Bayam Segar'), findsOneWidget);
    expect(
      find.widgetWithText(TextFormField, 'Di laci bawah kulkas'),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const Key('bury-form-loss')), '15000');
    await tester.enterText(find.byKey(const Key('bury-form-weight')), '300');
    await tester.ensureVisible(find.byKey(const Key('bury-form-submit')));
    await tester.tap(find.byKey(const Key('bury-form-submit')));
    await tester.pumpAndSettle();

    expect(postedPath, '/api/graveyard/move/42/');
    expect(postedBody?['estimated_loss'], 15000.0);
    expect(postedBody?['weight_g'], 300.0);
    expect(find.text('Bayam Segar dipindahkan ke Graveyard.'), findsOneWidget);
  });
}
