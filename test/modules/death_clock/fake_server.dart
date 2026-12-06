import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:zero_spoil_zero_waste_mobile/core/api_client.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/death_clock/models/dates.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/death_clock/models/pantry_choices.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

import 'fixtures.dart';

/// Server palsu yang meniru `/api/death-clock/` di Django (lihat death_clock/api_views.py):
/// filter daftar, tambah/ubah/hapus, sudah diolah/kembalikan, jumlah, ringkasan, dan data contoh.
/// Data disimpan di memori, jadi tes bisa memeriksa isi "database" setelah aksi.
class FakeDeathClockServer {
  FakeDeathClockServer({List<Map<String, dynamic>>? items}) {
    final initial =
        items ??
        (jsonDecode(pantryItemsJson) as List).cast<Map<String, dynamic>>();
    for (final item in initial) {
      _items[item['id'] as int] = Map<String, dynamic>.of(item);
    }
    _nextId = _items.keys.fold(0, (max, id) => id > max ? id : max) + 1;
  }

  final _items = <int, Map<String, dynamic>>{};
  late int _nextId;

  /// Semua request yang diterima, berurutan.
  final requests = <http.Request>[];

  /// Paksa balasan error untuk `'METHOD /path/'`, mis. `{'GET /api/death-clock/items/': 500}`.
  final failures = <String, int>{};

  /// Error per field yang dikembalikan `POST/PUT items/` (status 400), bila diisi.
  Map<String, List<String>>? fieldErrors;

  /// Bila diisi, balasan `quantity/` ditahan sampai completer ini selesai.
  Completer<void>? holdQuantity;

  /// Jumlah request `quantity/` yang sedang ditahan.
  int quantityInFlight = 0;

  late final ApiClient api = ApiClient(
    baseUrl: 'https://pws.example',
    httpClient: MockClient(_handle),
  );

  /// Isi "database" saat ini.
  Map<String, dynamic>? item(int id) => _items[id];
  int get itemCount => _items.length;

  /// Request ke path tertentu, mis. `requestsTo('POST', '/api/death-clock/items/')`.
  List<http.Request> requestsTo(String method, String path) => requests
      .where((request) => request.method == method && request.url.path == path)
      .toList();

  Future<http.Response> _handle(http.Request request) async {
    requests.add(request);
    final method = request.method;
    final path = request.url.path;

    // Request jumlah bisa ditahan dulu (sebelum sukses maupun gagal) untuk menguji optimistic UI.
    if (method == 'POST' && path.endsWith('/quantity/')) {
      quantityInFlight++;
      await holdQuantity?.future;
      quantityInFlight--;
    }

    final failure = failures['$method $path'];
    if (failure != null) return http.Response('error', failure);

    if (path == '/api/auth/login/') {
      return _json({
        'user': {'id': 1, 'username': 'evan'},
        'csrf_token': 'token',
      });
    }

    const base = '/api/death-clock';
    if (path == '$base/items/') {
      return method == 'POST' ? _create(_body(request)) : _list(request.url);
    }
    if (path == '$base/summary/') return _json(_summary());
    if (path == '$base/demo-data/') return _seed();

    final match = RegExp('^$base/items/(\\d+)/(\\w+/)?\$').firstMatch(path);
    final item = match == null ? null : _items[int.parse(match.group(1)!)];
    if (match == null || item == null)
      return _json({'detail': 'Data tidak ditemukan.'}, 404);

    switch ((method, match.group(2))) {
      case ('GET', null):
        return _json(item);
      case ('PUT', null):
        return _update(item, _body(request));
      case ('DELETE', null):
        _items.remove(item['id']);
        return http.Response('', 204);
      case ('POST', 'resurrect/'):
        item['resurrected_at'] ??= DateTime.now().toIso8601String();
        _refreshDerived(item);
        return _json(item);
      case ('POST', 'revive/'):
        item['resurrected_at'] = null;
        _refreshDerived(item);
        return _json(item);
      case ('POST', 'quantity/'):
        final delta = _body(request)['delta'] as int;
        final quantity = (item['quantity'] as int) + delta;
        item['quantity'] = quantity.clamp(
          PantryChoices.minQuantity,
          PantryChoices.maxQuantity,
        );
        return _json(item);
    }
    return _json({'detail': 'Metode tidak diizinkan.'}, 405);
  }

  http.Response _list(Uri url) {
    final status = url.queryParameters['status'];
    final query = (url.queryParameters['q'] ?? '').toLowerCase();
    final items = _items.values.where((item) {
      final matchesStatus = status == null
          ? item['status'] != 'RESURRECTED'
          : item['status'] == status;
      final matchesQuery = (item['name'] as String).toLowerCase().contains(
        query,
      );
      return matchesStatus && matchesQuery;
    }).toList();
    return _json(items);
  }

  http.Response _create(Map<String, dynamic> body) {
    final errors = _validate(body);
    if (errors != null) return _json(errors, 400);
    final item = <String, dynamic>{'id': _nextId++, 'resurrected_at': null};
    _apply(item, body);
    _items[item['id'] as int] = item;
    return _json(item, 201);
  }

  http.Response _update(Map<String, dynamic> item, Map<String, dynamic> body) {
    final errors = _validate(body);
    if (errors != null) return _json(errors, 400);
    _apply(item, body);
    return _json(item);
  }

  Map<String, List<String>>? _validate(Map<String, dynamic> body) {
    if (fieldErrors != null) return fieldErrors;
    if ((body['name'] as String? ?? '').trim().isEmpty) {
      return {
        'name': ['Bidang ini tidak boleh kosong.'],
      };
    }
    return null;
  }

  /// Simpan field dari body, lalu hitung field turunan seperti serializer Django.
  void _apply(Map<String, dynamic> item, Map<String, dynamic> body) {
    final purchase = DateTime.parse(body['purchase_date'] as String);
    final expiry = body['expiry_date'] as String?;
    item
      ..['name'] = (body['name'] as String).trim()
      ..['category'] = body['category']
      ..['quantity'] = body['quantity']
      ..['unit'] = body['unit']
      ..['storage'] = body['storage']
      ..['purchase_date'] = body['purchase_date']
      // Perkiraan palsu: 7 hari setelah tanggal beli.
      ..['expiry_date'] =
          expiry ?? apiDate(purchase.add(const Duration(days: 7)))
      ..['expiry_is_estimate'] = expiry == null
      ..['notes'] = body['notes'] ?? '';
    _refreshDerived(item);
  }

  void _refreshDerived(Map<String, dynamic> item) {
    final today = dateOnly(DateTime.now());
    final days = DateTime.parse(item['expiry_date'] as String)
        .difference(today)
        .inDays;
    final resurrected = item['resurrected_at'] != null;
    final status = resurrected
        ? 'RESURRECTED'
        : days <= 0
        ? 'FLATLINING'
        : days <= 3
        ? 'CRITICAL'
        : 'STABLE';
    item
      ..['category_label'] = PantryChoices.labelOf(
        PantryChoices.categories,
        item['category'] as String,
      )
      ..['unit_label'] = PantryChoices.labelOf(
        PantryChoices.units,
        item['unit'] as String,
      )
      ..['storage_label'] = PantryChoices.labelOf(
        PantryChoices.storages,
        item['storage'] as String,
      )
      ..['days_left'] = days
      ..['countdown_label'] = days < 0
          ? 'Lewat ${-days} hari'
          : days == 0
          ? 'Hari ini'
          : days == 1
          ? 'Besok'
          : '$days hari lagi'
      ..['status'] = status
      ..['status_label'] = status[0] + status.substring(1).toLowerCase()
      ..['life_percent'] = days <= 0 ? 0 : 50
      ..['is_resurrected'] = resurrected
      ..['created_at'] ??= DateTime.now().toIso8601String()
      ..['updated_at'] = DateTime.now().toIso8601String();
  }

  Map<String, dynamic> _summary() {
    int count(String status) =>
        _items.values.where((item) => item['status'] == status).length;
    final counts = {
      for (final status in ['FLATLINING', 'CRITICAL', 'STABLE', 'RESURRECTED'])
        status: count(status),
    };
    counts['ACTIVE'] =
        counts['FLATLINING']! + counts['CRITICAL']! + counts['STABLE']!;
    return {'counts': counts, 'critical_days': 3};
  }

  http.Response _seed() {
    if (_items.isNotEmpty) {
      return _json({
        'detail':
            'Data contoh hanya bisa diisi saat inventarismu masih kosong.',
      }, 409);
    }
    final today = dateOnly(DateTime.now());
    for (var i = 1; i <= 50; i++) {
      _create({
        'name': 'Contoh $i',
        'category': 'VEG',
        'quantity': 1,
        'unit': 'pcs',
        'storage': 'FRIDGE',
        'purchase_date': apiDate(today),
        'expiry_date': apiDate(today.add(Duration(days: i))),
        'notes': '',
      });
    }
    return _json({'created': 50, 'counts': _summary()['counts']}, 201);
  }

  static Map<String, dynamic> _body(http.Request request) =>
      request.body.isEmpty
      ? const {}
      : jsonDecode(request.body) as Map<String, dynamic>;

  static http.Response _json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

/// Aplikasi minimal untuk widget test: Provider [ApiClient] + tema aplikasi.
Widget testApp(ApiClient api, Widget home) =>
    ChangeNotifierProvider<ApiClient>.value(
      value: api,
      child: MaterialApp(theme: AppTheme.dark(), home: home),
    );

/// Layar setinggi HP supaya semua isi halaman ikut dirender.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(420, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}
