import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:zero_spoil_zero_waste_mobile/core/api_client.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/dead_drop/dead_drop_form_screen.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/dead_drop/dead_drop_location_service.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/dead_drop/models/food_listing.dart';

class _FakeLocationService extends DeadDropLocationService {
  _FakeLocationService({this.coords, this.error});

  final DeadDropCoordinates? coords;
  final DeadDropLocationException? error;
  bool openedLocationSettings = false;
  bool openedAppSettings = false;

  @override
  Future<DeadDropCoordinates> getCurrentCoordinates() async {
    if (error != null) throw error!;
    return coords!;
  }

  @override
  Future<bool> openLocationSettings() async {
    openedLocationSettings = true;
    return true;
  }

  @override
  Future<bool> openAppSettings() async {
    openedAppSettings = true;
    return true;
  }
}

Map<String, dynamic> _createdListingJson() => {
  'id': 42,
  'food_name': 'Nasi Uduk',
  'description': 'Masih hangat, sisa 2 porsi',
  'pickup_location': 'Kutek Depok',
  'pickup_time': '2026-12-10T12:00:00Z',
  'pickup_notes': 'Ketemu di depan gerbang kos',
  'latitude': -6.364512,
  'longitude': 106.828689,
  'status': 'available',
  'status_label': 'Available',
  'owner': 'poster',
  'reserved_by': null,
  'created_at': '2026-12-05T14:00:00Z',
  'updated_at': '2026-12-05T14:00:00Z',
  'claimed_at': null,
};

Future<void> _fillValidForm(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('dd-form-food-name')), 'Nasi Uduk');
  await tester.enterText(
    find.byKey(const Key('dd-form-description')),
    'Masih hangat, sisa 2 porsi',
  );
  await tester.enterText(
    find.byKey(const Key('dd-form-pickup-location')),
    'Kutek Depok',
  );
  await tester.enterText(
    find.byKey(const Key('dd-form-pickup-notes')),
    'Ketemu di depan gerbang kos',
  );
  await tester.enterText(find.byKey(const Key('dd-form-latitude')), '-6.364512');
  await tester.enterText(find.byKey(const Key('dd-form-longitude')), '106.828689');
}

void main() {
  testWidgets('validates required fields and coordinate ranges before posting', (
    tester,
  ) async {
    var postCalls = 0;
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        postCalls++;
        return http.Response('{}', 201);
      }),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: const MaterialApp(home: DeadDropFormScreen()),
      ),
    );

    await tester.ensureVisible(find.byKey(const Key('dd-form-submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dd-form-submit')));
    await tester.pumpAndSettle();

    expect(postCalls, 0);
    expect(find.text('Nama makanan wajib diisi.'), findsOneWidget);
    expect(find.text('Latitude wajib diisi.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('dd-form-latitude')), '95');
    await tester.enterText(find.byKey(const Key('dd-form-longitude')), '-190');
    await tester.ensureVisible(find.byKey(const Key('dd-form-submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dd-form-submit')));
    await tester.pumpAndSettle();

    expect(postCalls, 0);
    expect(find.text('Latitude harus antara -90 dan 90.'), findsOneWidget);
    expect(find.text('Longitude harus antara -180 dan 180.'), findsOneWidget);
  });

  testWidgets('submits valid listing, shows snackbar, and pops created item', (
    tester,
  ) async {
    late Map<String, dynamic> sentBody;
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/auth/login/') {
          return http.Response(
            jsonEncode({
              'user': {'id': 1, 'username': 'poster'},
              'csrf_token': 'test-csrf-token',
            }),
            200,
          );
        }
        if (request.url.path == '/api/dead-drop/listings/' &&
            request.method == 'POST') {
          sentBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(jsonEncode(_createdListingJson()), 201);
        }
        return http.Response('{}', 404);
      }),
    );
    await api.login('poster', 'password');

    FoodListing? result;
    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<FoodListing>(
                    MaterialPageRoute<FoodListing>(
                      builder: (_) => const DeadDropFormScreen(),
                    ),
                  );
                },
                child: const Text('Buka form'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka form'));
    await tester.pumpAndSettle();

    await _fillValidForm(tester);
    await tester.ensureVisible(find.byKey(const Key('dd-form-submit')));
    await tester.tap(find.byKey(const Key('dd-form-submit')));
    await tester.pumpAndSettle();

    expect(sentBody['food_name'], 'Nasi Uduk');
    expect(sentBody['pickup_location'], 'Kutek Depok');
    expect(sentBody['latitude'], -6.364512);
    expect(sentBody['longitude'], 106.828689);
    expect(result?.id, 42);
    expect(result?.foodName, 'Nasi Uduk');
    expect(
      find.text('Nasi Uduk berhasil dibagikan di Dead Drop.'),
      findsOneWidget,
    );
  });

  testWidgets('displays DRF field errors inline when server rejects submission', (
    tester,
  ) async {
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/auth/login/') {
          return http.Response(
            jsonEncode({
              'user': {'id': 1, 'username': 'poster'},
              'csrf_token': 'test-csrf-token',
            }),
            200,
          );
        }
        if (request.url.path == '/api/dead-drop/listings/' &&
            request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'pickup_time': ['Jadwal penjemputan harus di waktu mendatang.'],
            }),
            400,
          );
        }
        return http.Response('{}', 404);
      }),
    );
    await api.login('poster', 'password');

    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: const MaterialApp(home: DeadDropFormScreen()),
      ),
    );

    await _fillValidForm(tester);
    await tester.ensureVisible(find.byKey(const Key('dd-form-submit')));
    await tester.tap(find.byKey(const Key('dd-form-submit')));
    await tester.pumpAndSettle();

    expect(
      find.text('Jadwal penjemputan harus di waktu mendatang.'),
      findsOneWidget,
    );
    expect(find.text('Periksa lagi isian yang ditandai.'), findsOneWidget);
  });

  testWidgets('pre-fills form in edit mode and submits PUT request', (
    tester,
  ) async {
    final futurePickup = DateTime.now()
        .add(const Duration(days: 2))
        .toUtc()
        .toIso8601String();
    final existing = FoodListing.fromJson({
      ..._createdListingJson(),
      'pickup_time': futurePickup,
    });
    late Map<String, dynamic> sentBody;
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/auth/login/') {
          return http.Response(
            jsonEncode({
              'user': {'id': 1, 'username': 'poster'},
              'csrf_token': 'test-csrf-token',
            }),
            200,
          );
        }
        if (request.url.path == '/api/dead-drop/listings/42/' &&
            request.method == 'PUT') {
          sentBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              ..._createdListingJson(),
              'food_name': 'Nasi Uduk Spesial',
              'pickup_time': futurePickup,
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      }),
    );
    await api.login('poster', 'password');

    FoodListing? updated;
    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  updated = await Navigator.of(context).push<FoodListing>(
                    MaterialPageRoute<FoodListing>(
                      builder: (_) => DeadDropFormScreen(listing: existing),
                    ),
                  );
                },
                child: const Text('Buka edit'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka edit'));
    await tester.pumpAndSettle();

    expect(find.text('Edit listing'), findsOneWidget);
    expect(find.text('Simpan perubahan'), findsOneWidget);
    expect(find.text('Nasi Uduk'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('dd-form-food-name')),
      'Nasi Uduk Spesial',
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('dd-form-submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dd-form-submit')));
    await tester.pumpAndSettle();

    expect(sentBody['food_name'], 'Nasi Uduk Spesial');
    expect(updated?.foodName, 'Nasi Uduk Spesial');
    expect(find.text('Nasi Uduk Spesial berhasil diperbarui.'), findsOneWidget);
  });

  testWidgets('geocoding validates empty input and fills coordinates on success', (
    tester,
  ) async {
    var geocodeCalls = 0;
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/dead-drop/geocode/' &&
            request.method == 'GET') {
          geocodeCalls++;
          expect(request.url.queryParameters['q'], 'Asrama UI');
          return http.Response(
            jsonEncode({
              'latitude': -6.34835,
              'longitude': 106.829771,
              'display_name': 'Asrama UI, Depok',
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      }),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: const MaterialApp(home: DeadDropFormScreen()),
      ),
    );

    await tester.ensureVisible(find.byKey(const Key('dd-form-geocode')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dd-form-geocode')));
    await tester.pumpAndSettle();

    expect(geocodeCalls, 0);
    expect(
      find.text('Masukkan nama atau alamat lokasi dulu.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const Key('dd-form-pickup-location')),
      'Asrama UI',
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('dd-form-geocode')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dd-form-geocode')));
    await tester.pumpAndSettle();

    expect(geocodeCalls, 1);
    expect(
      find.text('Koordinat ditemukan: Asrama UI, Depok'),
      findsOneWidget,
    );
    final latField = tester.widget<TextFormField>(
      find.byKey(const Key('dd-form-latitude')),
    );
    final lonField = tester.widget<TextFormField>(
      find.byKey(const Key('dd-form-longitude')),
    );
    expect(latField.controller?.text, '-6.34835');
    expect(lonField.controller?.text, '106.829771');
  });

  testWidgets('shows server error message when geocoding fails', (tester) async {
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/dead-drop/geocode/') {
          return http.Response(
            jsonEncode({'detail': 'Lokasi tidak ditemukan.'}),
            404,
          );
        }
        return http.Response('{}', 404);
      }),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: const MaterialApp(home: DeadDropFormScreen()),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('dd-form-pickup-location')),
      'Tempat Tidak Ada',
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('dd-form-geocode')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dd-form-geocode')));
    await tester.pumpAndSettle();

    expect(find.text('Lokasi tidak ditemukan.'), findsOneWidget);
  });

  testWidgets('renders colored section headers and cancel button on form', (
    tester,
  ) async {
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((_) async => http.Response('{}', 200)),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: const MaterialApp(home: DeadDropFormScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1. INFORMASI MAKANAN'), findsOneWidget);
    expect(find.text('2. LOKASI & KOORDINAT'), findsOneWidget);
    expect(find.text('3. JADWAL & TITIK TEMU'), findsOneWidget);
    expect(find.byKey(const Key('dd-form-cancel')), findsOneWidget);
    expect(find.byKey(const Key('dd-form-gps')), findsOneWidget);
  });

  testWidgets(
    'GPS button fills coordinates and reverse-geocodes pickup address',
    (tester) async {
      var reverseCalls = 0;
      final api = ApiClient(
        baseUrl: 'https://example.test',
        httpClient: MockClient((request) async {
          if (request.url.path == '/api/dead-drop/reverse-geocode/' &&
              request.method == 'GET') {
            reverseCalls++;
            expect(request.url.queryParameters['lat'], '-6.364512');
            expect(request.url.queryParameters['lon'], '106.828689');
            return http.Response(
              jsonEncode({
                'latitude': -6.364512,
                'longitude': 106.828689,
                'display_name': 'Fasilkom UI, Depok, Jawa Barat',
              }),
              200,
            );
          }
          return http.Response('{}', 404);
        }),
      );
      final locationService = _FakeLocationService(
        coords: const DeadDropCoordinates(
          latitude: -6.364512,
          longitude: 106.828689,
        ),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<ApiClient>.value(
          value: api,
          child: MaterialApp(
            home: DeadDropFormScreen(locationService: locationService),
          ),
        ),
      );

      await tester.ensureVisible(find.byKey(const Key('dd-form-gps')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dd-form-gps')));
      await tester.pumpAndSettle();

      expect(reverseCalls, 1);
      final locationField = tester.widget<TextFormField>(
        find.byKey(const Key('dd-form-pickup-location')),
      );
      final latField = tester.widget<TextFormField>(
        find.byKey(const Key('dd-form-latitude')),
      );
      final lonField = tester.widget<TextFormField>(
        find.byKey(const Key('dd-form-longitude')),
      );
      expect(locationField.controller?.text, 'Fasilkom UI, Depok, Jawa Barat');
      expect(latField.controller?.text, '-6.364512');
      expect(lonField.controller?.text, '106.828689');
      expect(
        find.text('Lokasi GPS ditemukan: Fasilkom UI, Depok, Jawa Barat'),
        findsOneWidget,
      );
    },
  );

  testWidgets('GPS button keeps coordinates when reverse geocoding fails', (
    tester,
  ) async {
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/dead-drop/reverse-geocode/') {
          return http.Response(
            jsonEncode({'detail': 'Layanan pencarian lokasi sedang tidak tersedia.'}),
            503,
          );
        }
        return http.Response('{}', 404);
      }),
    );
    final locationService = _FakeLocationService(
      coords: const DeadDropCoordinates(
        latitude: -6.34835,
        longitude: 106.829771,
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: MaterialApp(
          home: DeadDropFormScreen(locationService: locationService),
        ),
      ),
    );

    await tester.ensureVisible(find.byKey(const Key('dd-form-gps')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dd-form-gps')));
    await tester.pumpAndSettle();

    final latField = tester.widget<TextFormField>(
      find.byKey(const Key('dd-form-latitude')),
    );
    final lonField = tester.widget<TextFormField>(
      find.byKey(const Key('dd-form-longitude')),
    );
    expect(latField.controller?.text, '-6.34835');
    expect(lonField.controller?.text, '106.829771');
    expect(
      find.text(
        'Koordinat GPS berhasil diambil. Alamat otomatis tidak tersedia, silakan isi nama lokasi secara manual.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'GPS button shows error message and settings action when GPS is disabled',
    (tester) async {
      final api = ApiClient(
        baseUrl: 'https://example.test',
        httpClient: MockClient((_) async => http.Response('{}', 200)),
      );
      final locationService = _FakeLocationService(
        error: const DeadDropLocationException(
          'Aktifkan layanan lokasi (GPS) di perangkatmu terlebih dahulu.',
          canOpenLocationSettings: true,
        ),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<ApiClient>.value(
          value: api,
          child: MaterialApp(
            home: DeadDropFormScreen(locationService: locationService),
          ),
        ),
      );

      await tester.ensureVisible(find.byKey(const Key('dd-form-gps')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dd-form-gps')));
      await tester.pumpAndSettle();

      expect(
        find.text('Aktifkan layanan lokasi (GPS) di perangkatmu terlebih dahulu.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('dd-form-gps-settings')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('dd-form-gps-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dd-form-gps-settings')));
      await tester.pumpAndSettle();

      expect(locationService.openedLocationSettings, isTrue);
    },
  );
}
