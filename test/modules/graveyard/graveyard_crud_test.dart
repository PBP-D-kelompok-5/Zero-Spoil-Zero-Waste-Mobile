import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:zero_spoil_zero_waste_mobile/core/api_client.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/graveyard/graveyard_screen.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

class _FakeGraveyardServer {
  final List<Map<String, dynamic>> items = [
    {
      'id': 1,
      'name': 'Susu UHT',
      'category': 'DAIRY',
      'category_label': 'Produk Olahan Susu',
      'reason': 'EXPIRED',
      'reason_label': 'Sudah melewati tanggal kedaluwarsa',
      'notes': 'Terlupa di belakang kulkas',
      'expiry_date': '2026-12-01',
      'disposed_at': '2026-12-05',
      'quantity': 1,
      'unit': 'l',
      'unit_label': 'liter',
      'weight_g': 1000.0,
      'effective_weight_kg': 1.0,
      'estimated_loss': 18000.0,
      'estimated_carbon_kg': 8.0,
      'created_at': '2026-12-05T10:00:00+07:00',
      'updated_at': '2026-12-05T10:00:00+07:00',
    },
  ];
  int nextId = 2;
  bool failNextCreateWith400 = false;
  bool failNextDelete = false;
  bool failNextListWithNetworkError = false;

  Future<http.Response> handle(http.Request request) async {
    final path = request.url.path;

    if (path == '/api/auth/login/') {
      return http.Response(
        jsonEncode({
          'status': true,
          'user': {'id': 1, 'username': 'adam'},
          'csrf_token': 'csrf-token',
        }),
        200,
      );
    }

    if (path == '/api/graveyard/analytics/') {
      final totalLoss = items.fold<double>(
        0,
        (sum, row) => sum + ((row['estimated_loss'] as num?)?.toDouble() ?? 0),
      );
      return http.Response(
        jsonEncode({
          'analytics': {
            'total_this_month': items.length,
            'loss_this_month': totalLoss,
            'weight_this_month_kg': 1.0,
            'top_category': null,
            'top_reason': null,
            'total_items': items.length,
            'total_loss': totalLoss,
            'total_weight_kg': 1.0,
            'total_carbon_kg': 8.0,
            'month_name': 'Desember 2026',
            'category_breakdown': [],
          },
          'wrapped': [],
        }),
        200,
      );
    }

    if (path == '/api/graveyard/items/' && request.method == 'GET') {
      if (failNextListWithNetworkError) {
        failNextListWithNetworkError = false;
        throw const SocketException('Offline');
      }
      return http.Response(jsonEncode(items), 200);
    }

    if (path == '/api/graveyard/items/' && request.method == 'POST') {
      if (failNextCreateWith400) {
        failNextCreateWith400 = false;
        return http.Response(
          jsonEncode({
            'name': ['Nama bahan dari server tidak valid.'],
          }),
          400,
        );
      }
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final created = <String, dynamic>{
        'id': nextId++,
        'name': body['name'],
        'category': body['category'] ?? 'OTHER',
        'category_label': 'Sayur & Buah',
        'reason': body['reason'] ?? 'EXPIRED',
        'reason_label': 'Sudah melewati tanggal kedaluwarsa',
        'notes': body['notes'] ?? '',
        'expiry_date': body['expiry_date'],
        'disposed_at': body['disposed_at'] ?? '2026-12-07',
        'quantity': body['quantity'] ?? 1,
        'unit': body['unit'] ?? 'pcs',
        'unit_label': 'buah',
        'weight_g': (body['weight_g'] as num?)?.toDouble() ?? 0.0,
        'effective_weight_kg': 0.25,
        'estimated_loss': (body['estimated_loss'] as num?)?.toDouble() ?? 0.0,
        'estimated_carbon_kg': 0.5,
        'created_at': '2026-12-07T10:00:00+07:00',
        'updated_at': '2026-12-07T10:00:00+07:00',
      };
      items.insert(0, created);
      return http.Response(jsonEncode(created), 201);
    }

    final detailMatch = RegExp(r'^/api/graveyard/items/(\d+)/$').firstMatch(path);
    if (detailMatch != null) {
      final id = int.parse(detailMatch.group(1)!);
      final idx = items.indexWhere((row) => row['id'] == id);
      if (idx == -1) return http.Response('{"detail":"Not found."}', 404);

      if (request.method == 'GET') {
        return http.Response(jsonEncode(items[idx]), 200);
      }
      if (request.method == 'PUT' || request.method == 'PATCH') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final updated = <String, dynamic>{
          ...items[idx],
          ...body,
        };
        items[idx] = updated;
        return http.Response(jsonEncode(updated), 200);
      }
      if (request.method == 'DELETE') {
        if (failNextDelete) {
          failNextDelete = false;
          return http.Response(jsonEncode({'detail': 'Gagal menghapus di server'}), 500);
        }
        items.removeAt(idx);
        return http.Response('', 204);
      }
    }

    return http.Response('{}', 404);
  }
}

Widget _wrapApp(ApiClient api) => ChangeNotifierProvider<ApiClient>.value(
      value: api,
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: const GraveyardScreen(),
      ),
    );

void main() {
  setUpAll(() => AppTheme.googleFontsEnabled = false);

  testWidgets(
      'alur Create lewat FAB memvalidasi input, menangani error 400 server, lalu menyimpan',
      (tester) async {
    final server = _FakeGraveyardServer();
    final api = ApiClient(
      baseUrl: 'https://pws.example',
      httpClient: MockClient(server.handle),
    );
    await api.login('adam', 'pw');

    await tester.pumpWidget(_wrapApp(api));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('graveyard-add-fab')));
    await tester.pumpAndSettle();

    // Validasi client-side: nama kosong dan jumlah 0 ditolak.
    await tester.enterText(find.byKey(const Key('graveyard-form-quantity')), '0');
    await tester.ensureVisible(find.byKey(const Key('graveyard-form-submit')));
    await tester.tap(find.byKey(const Key('graveyard-form-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Nama bahan makanan wajib diisi.'), findsOneWidget);
    expect(find.text('Jumlah bahan minimal 1 (maks. 9999).'), findsOneWidget);

    // Isi form valid lalu picu error 400 dari server.
    await tester.enterText(
      find.byKey(const Key('graveyard-form-name')),
      'Bayam Organik',
    );
    await tester.enterText(find.byKey(const Key('graveyard-form-quantity')), '2');
    await tester.enterText(find.byKey(const Key('graveyard-form-loss')), '12000');
    server.failNextCreateWith400 = true;

    await tester.ensureVisible(find.byKey(const Key('graveyard-form-submit')));
    await tester.tap(find.byKey(const Key('graveyard-form-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Nama bahan dari server tidak valid.'), findsOneWidget);
    expect(find.text('Periksa lagi isian yang ditandai.'), findsOneWidget);

    // Kirim ulang berhasil.
    await tester.ensureVisible(find.byKey(const Key('graveyard-form-submit')));
    await tester.tap(find.byKey(const Key('graveyard-form-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Bayam Organik'), findsOneWidget);
    expect(find.text('Batu Nisan Pangan (2)'), findsOneWidget);
    expect(
      find.text('Catatan "Bayam Organik" ditambahkan ke Graveyard.'),
      findsOneWidget,
    );
  });

  testWidgets('alur Edit dapat dijalankan dari kartu maupun halaman detail',
      (tester) async {
    final server = _FakeGraveyardServer();
    final api = ApiClient(
      baseUrl: 'https://pws.example',
      httpClient: MockClient(server.handle),
    );
    await api.login('adam', 'pw');

    await tester.pumpWidget(_wrapApp(api));
    await tester.pumpAndSettle();

    // Edit dari kartu daftar.
    await tester.tap(find.byKey(const Key('graveyard-item-edit-1')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('graveyard-form-name')),
      'Susu UHT Full Cream',
    );
    await tester.ensureVisible(find.byKey(const Key('graveyard-form-submit')));
    await tester.tap(find.byKey(const Key('graveyard-form-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Susu UHT Full Cream'), findsOneWidget);

    // Masuk ke detail lalu edit lagi.
    await tester.tap(find.byKey(const Key('graveyard-item-1')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('graveyard-detail-edit')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('graveyard-form-name')),
      'Susu UHT Cokelat',
    );
    await tester.ensureVisible(find.byKey(const Key('graveyard-form-submit')));
    await tester.tap(find.byKey(const Key('graveyard-form-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Susu UHT Cokelat'), findsWidgets);

    // Kembali ke daftar: item sudah terbarui di controller.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Susu UHT Cokelat'), findsOneWidget);
  });

  testWidgets(
      'alur Delete lewat dialog Sang Maut mendukung batal, rollback saat gagal, dan hapus optimistis',
      (tester) async {
    final server = _FakeGraveyardServer();
    final api = ApiClient(
      baseUrl: 'https://pws.example',
      httpClient: MockClient(server.handle),
    );
    await api.login('adam', 'pw');

    await tester.pumpWidget(_wrapApp(api));
    await tester.pumpAndSettle();

    // 1. Buka dialog lalu batalkan -> item tetap ada.
    await tester.tap(find.byKey(const Key('graveyard-item-delete-1')));
    await tester.pumpAndSettle();
    expect(find.text('Panggil Sang Maut?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('graveyard-delete-cancel')));
    await tester.pumpAndSettle();
    expect(find.text('Susu UHT'), findsOneWidget);

    // 2. Konfirmasi saat server gagal -> rollback dan tampilkan pesan error.
    server.failNextDelete = true;
    await tester.tap(find.byKey(const Key('graveyard-item-delete-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('graveyard-delete-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Susu UHT'), findsOneWidget);
    expect(find.text('Gagal menghapus di server'), findsOneWidget);

    // 3. Konfirmasi berhasil -> item terhapus dan empty state muncul.
    await tester.tap(find.byKey(const Key('graveyard-item-delete-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('graveyard-delete-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Susu UHT'), findsNothing);
    expect(
      find.text('Arwah "Susu UHT" telah dilenyapkan dari Graveyard.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('graveyard-empty-add')), findsOneWidget);
  });

  testWidgets('cache offline mempertahankan data saat muat ulang gagal karena jaringan',
      (tester) async {
    final server = _FakeGraveyardServer();
    final api = ApiClient(
      baseUrl: 'https://pws.example',
      httpClient: MockClient(server.handle),
    );
    await api.login('adam', 'pw');

    await tester.pumpWidget(_wrapApp(api));
    await tester.pumpAndSettle();
    expect(find.text('Susu UHT'), findsOneWidget);

    // Picu refresh saat jaringan mati.
    server.failNextListWithNetworkError = true;
    await tester.tap(find.byTooltip('Muat ulang'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('graveyard-offline-banner')), findsOneWidget);
    expect(find.text('Susu UHT'), findsOneWidget);
  });
}
