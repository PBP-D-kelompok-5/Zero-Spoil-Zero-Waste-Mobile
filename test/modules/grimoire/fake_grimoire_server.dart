import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:zero_spoil_zero_waste_mobile/core/api_client.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

/// Server palsu yang meniru `/api/grimoire/` di Django (lihat preservation_grimoire/api_views.py):
/// daftar dengan filter `q` dan `category`, detail, tambah, ubah/hapus hanya oleh author,
/// dan upvote toggle per pengguna. Data disimpan di memori supaya tes bisa memeriksa hasil aksi.
class FakeGrimoireServer {
  FakeGrimoireServer({List<Map<String, dynamic>>? guides}) {
    for (final guide in guides ?? sampleGuides()) {
      final copy = Map<String, dynamic>.of(guide);
      final upvoters = (copy.remove('upvoters') as List?)?.cast<String>() ?? const [];
      _guides[copy['id'] as int] = copy;
      _upvoters[copy['id'] as int] = {...upvoters};
    }
    _nextId = _guides.keys.fold(0, (max, id) => id > max ? id : max) + 1;
  }

  static const _base = '/api/grimoire/guides/';
  static const categoryLabels = {
    'VEG': 'Sayur & Buah',
    'MEAT': 'Daging & Protein',
    'DAIRY': 'Produk Olahan Susu',
    'GRAIN': 'Biji-bijian & Makanan Kering',
    'OTHER': 'Lainnya',
  };
  static const requiredFields = [
    'title',
    'preservation_method',
    'content',
    'smell_indicator',
    'texture_indicator',
    'visual_indicator',
  ];

  final _guides = <int, Map<String, dynamic>>{};
  final _upvoters = <int, Set<String>>{};
  late int _nextId;
  String? _username;

  /// Semua request yang diterima, berurutan.
  final requests = <http.Request>[];

  /// Paksa balasan error untuk `'METHOD /path/'`, mis. `{'GET /api/grimoire/guides/': 500}`.
  final failures = <String, int>{};

  late final ApiClient api = ApiClient(
    baseUrl: 'https://pws.example',
    httpClient: MockClient(_handle),
  );

  /// Isi "database" saat ini.
  Map<String, dynamic>? guide(int id) => _guides[id];
  int get guideCount => _guides.length;
  Set<String> upvotersOf(int id) => _upvoters[id] ?? const {};

  List<http.Request> requestsTo(String method, String path) => requests
      .where((request) => request.method == method && request.url.path == path)
      .toList();

  Map<String, dynamic> bodyOf(http.Request request) =>
      jsonDecode(request.body) as Map<String, dynamic>;

  Future<http.Response> _handle(http.Request request) async {
    requests.add(request);
    final method = request.method;
    final path = request.url.path;

    final failure = failures['$method $path'];
    if (failure != null) return _json({'detail': 'Kesalahan server palsu.'}, failure);

    if (path == '/api/auth/login/') {
      _username = _body(request)['username'] as String;
      return _json({
        'user': {'id': 1, 'username': _username},
        'csrf_token': 'token',
      });
    }

    if (path == _base) {
      if (method == 'GET') return _list(request.url);
      if (method == 'POST') return _create(request);
      return _json({'detail': 'Metode tidak diizinkan.'}, 405);
    }

    final match = RegExp(r'^/api/grimoire/guides/(\d+)/(upvote/)?$').firstMatch(path);
    final id = match == null ? null : int.parse(match.group(1)!);
    final guide = id == null ? null : _guides[id];
    if (guide == null) return _json({'detail': 'Data tidak ditemukan.'}, 404);

    if (match!.group(2) != null) {
      if (method != 'POST') return _json({'detail': 'Metode tidak diizinkan.'}, 405);
      return _upvote(guide);
    }
    if (method == 'GET') return _json(_present(guide));

    final denied = _requireAuthor(guide);
    if (denied != null) return denied;
    switch (method) {
      case 'PUT':
        return _update(guide, _body(request), partial: false);
      case 'PATCH':
        return _update(guide, _body(request), partial: true);
      case 'DELETE':
        _guides.remove(id);
        _upvoters.remove(id);
        return http.Response('', 204);
    }
    return _json({'detail': 'Metode tidak diizinkan.'}, 405);
  }

  http.Response _list(Uri url) {
    final query = (url.queryParameters['q'] ?? '').toLowerCase();
    final category = (url.queryParameters['category'] ?? '').toUpperCase();
    final guides = _guides.values.where((guide) {
      final matchesCategory = category.isEmpty || guide['category'] == category;
      final matchesQuery = query.isEmpty ||
          ['title', 'preservation_method', 'content']
              .any((field) => (guide[field] as String).toLowerCase().contains(query));
      return matchesCategory && matchesQuery;
    }).toList()
      ..sort((a, b) => (b['id'] as int).compareTo(a['id'] as int)); // terbaru dulu
    return _json(guides.map(_present).toList());
  }

  http.Response _create(http.Request request) {
    if (_username == null) return _notLoggedIn();
    final body = _body(request);
    final errors = _validate(body, partial: false);
    if (errors.isNotEmpty) return _json(errors, 400);
    final guide = <String, dynamic>{'id': _nextId++, 'author': _username};
    _apply(guide, body);
    _guides[guide['id'] as int] = guide;
    _upvoters[guide['id'] as int] = {};
    return _json(_present(guide), 201);
  }

  http.Response _update(Map<String, dynamic> guide, Map<String, dynamic> body,
      {required bool partial}) {
    final errors = _validate(body, partial: partial);
    if (errors.isNotEmpty) return _json(errors, 400);
    _apply(guide, body);
    return _json(_present(guide));
  }

  http.Response _upvote(Map<String, dynamic> guide) {
    if (_username == null) return _notLoggedIn();
    final voters = _upvoters.putIfAbsent(guide['id'] as int, () => {});
    final upvoted = !voters.contains(_username);
    if (upvoted) {
      voters.add(_username!);
    } else {
      voters.remove(_username);
    }
    return _json({
      'id': guide['id'],
      'is_upvoted': upvoted,
      'total_upvotes': voters.length,
    });
  }

  http.Response? _requireAuthor(Map<String, dynamic> guide) {
    if (_username == null) return _notLoggedIn();
    if (guide['author'] != _username) {
      return _json(
        {'detail': 'Anda tidak memiliki izin untuk mengubah atau menghapus panduan ini.'},
        403,
      );
    }
    return null;
  }

  Map<String, List<String>> _validate(Map<String, dynamic> body, {required bool partial}) {
    final errors = <String, List<String>>{};
    for (final field in requiredFields) {
      if (partial && !body.containsKey(field)) continue;
      if ((body[field] as String? ?? '').trim().isEmpty) {
        errors[field] = ['Bidang ini tidak boleh kosong.'];
      }
    }
    final category = body['category'];
    if (category != null && !categoryLabels.containsKey(category)) {
      errors['category'] = ['"$category" bukan pilihan yang valid.'];
    }
    return errors;
  }

  void _apply(Map<String, dynamic> guide, Map<String, dynamic> body) {
    for (final field in [...requiredFields, 'category']) {
      if (body.containsKey(field)) guide[field] = body[field];
    }
    guide['category'] ??= 'OTHER';
    guide['updated_at'] = DateTime.now().toIso8601String();
    guide['created_at'] ??= guide['updated_at'];
  }

  /// Bentuk JSON seperti PreservationGuideSerializer, dari sudut pandang pengguna yang login.
  Map<String, dynamic> _present(Map<String, dynamic> guide) {
    final voters = _upvoters[guide['id']] ?? const <String>{};
    return {
      ...guide,
      'category_label': categoryLabels[guide['category']] ?? '',
      'total_upvotes': voters.length,
      'is_upvoted': _username != null && voters.contains(_username),
    };
  }

  static http.Response _notLoggedIn() =>
      _json({'detail': 'Data autentikasi tidak diberikan.'}, 403);

  static Map<String, dynamic> _body(http.Request request) => request.body.isEmpty
      ? const {}
      : jsonDecode(request.body) as Map<String, dynamic>;

  static http.Response _json(Object body, [int status = 200]) => http.Response(
        jsonEncode(body),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
}

/// Tiga panduan contoh: dua milik `syarif`, satu milik `tetangga`.
List<Map<String, dynamic>> sampleGuides() => [
      {
        'id': 1,
        'title': 'Membekukan Daging Ayam per Porsi',
        'category': 'MEAT',
        'preservation_method': 'Freezing',
        'content': 'Potong, bungkus rapat per porsi, lalu bekukan.',
        'smell_indicator': 'Layak: hampir tidak berbau.',
        'texture_indicator': 'Layak: kenyal, tidak berlendir.',
        'visual_indicator': 'Layak: merah muda pucat.',
        'author': 'syarif',
        'created_at': '2026-12-01T10:00:00+07:00',
        'updated_at': '2026-12-01T10:00:00+07:00',
        'upvoters': ['tetangga', 'evan'],
      },
      {
        'id': 2,
        'title': 'Acar Timun Kilat',
        'category': 'VEG',
        'preservation_method': 'Pickling',
        'content': 'Rendam timun dalam larutan cuka, garam, dan gula.',
        'smell_indicator': 'Layak: asam segar.',
        'texture_indicator': 'Layak: renyah.',
        'visual_indicator': 'Layak: larutan jernih.',
        'author': 'syarif',
        'created_at': '2026-12-02T10:00:00+07:00',
        'updated_at': '2026-12-02T10:00:00+07:00',
        'upvoters': <String>[],
      },
      {
        'id': 3,
        'title': 'Menyimpan Beras Agar Tidak Berkutu',
        'category': 'GRAIN',
        'preservation_method': 'Airtight Storage',
        'content': 'Simpan di wadah kedap udara dengan daun salam.',
        'smell_indicator': 'Rusak: bau apek.',
        'texture_indicator': 'Rusak: menggumpal.',
        'visual_indicator': 'Rusak: ada kutu.',
        'author': 'tetangga',
        'created_at': '2026-12-03T10:00:00+07:00',
        'updated_at': '2026-12-03T10:00:00+07:00',
        'upvoters': ['syarif'],
      },
    ];

/// Aplikasi minimal untuk widget test: Provider [ApiClient] + tema aplikasi.
Widget grimoireTestApp(ApiClient api, Widget home) => ChangeNotifierProvider<ApiClient>.value(
      value: api,
      child: MaterialApp(theme: AppTheme.dark(), home: home),
    );

/// Halaman perantara yang membuka [page] lewat tombol "Buka" dan mencatat hasil `pop`-nya,
/// supaya tes bisa memeriksa nilai yang dikembalikan layar (mis. `true` setelah hapus).
class PopRecorder {
  Object? result;
  bool popped = false;

  Widget host(Widget Function() page) => Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                result = await Navigator.of(context).push<Object?>(
                  MaterialPageRoute(builder: (_) => page()),
                );
                popped = true;
              },
              child: const Text('Buka'),
            ),
          ),
        ),
      );
}

/// Layar setinggi HP supaya semua isi halaman ikut dirender.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(420, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}
