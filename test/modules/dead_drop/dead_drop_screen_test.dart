import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:zero_spoil_zero_waste_mobile/core/api_client.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/dead_drop/dead_drop_screen.dart';

class _FakeTileProvider extends TileProvider {
  static final Uint8List _transparentPng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
  );

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return MemoryImage(_transparentPng);
  }
}

const listingJson = <String, dynamic>{
  'id': 1,
  'food_name': 'Kangkung',
  'description': 'Masih segar',
  'pickup_location': 'Asrama UI',
  'pickup_time': '2026-11-27T20:51:00+07:00',
  'pickup_notes': 'Temui saya di gerbang',
  'latitude': -6.34835,
  'longitude': 106.829771,
  'status': 'available',
  'status_label': 'Available',
  'owner': 'TesAPI',
  'reserved_by': null,
  'created_at': '2026-11-20T20:49:35+07:00',
  'updated_at': '2026-11-20T20:49:35+07:00',
  'claimed_at': null,
};

void main() {
  testWidgets('shows the fetched listing and pickup location', (tester) async {
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/dead-drop/listings/');
        expect(request.url.queryParameters['status'], 'available');

        return http.Response(
          jsonEncode([listingJson]),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: const MaterialApp(home: DeadDropScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kangkung'), findsOneWidget);
    expect(find.text('Asrama UI'), findsOneWidget);
  });

  testWidgets('opens listing details when a card is tapped', (tester) async {
    final requestedPaths = <String>[];
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        requestedPaths.add(request.url.path);

        if (request.url.path == '/api/dead-drop/listings/') {
          return http.Response(jsonEncode([listingJson]), 200);
        }

        if (request.url.path == '/api/dead-drop/listings/1/') {
          return http.Response(jsonEncode(listingJson), 200);
        }

        return http.Response('{}', 404);
      }),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: const MaterialApp(home: DeadDropScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kangkung'));
    await tester.pumpAndSettle();

    expect(requestedPaths, contains('/api/dead-drop/listings/1/'));
    expect(find.text('Masih segar'), findsOneWidget);
    expect(find.text('Temui saya di gerbang'), findsOneWidget);
  });

  testWidgets('status filters request and display the selected listings', (
    tester,
  ) async {
    final requestedStatuses = <String?>[];
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        final status = request.url.queryParameters['status'];
        requestedStatuses.add(status);

        final listing = Map<String, dynamic>.from(listingJson);
        if (status == 'reserved') {
          listing['food_name'] = 'Bayam';
          listing['status'] = 'reserved';
          listing['status_label'] = 'Reserved';
        } else if (status == 'claimed') {
          listing['food_name'] = 'Jagung';
          listing['status'] = 'claimed';
          listing['status_label'] = 'Claimed';
        }

        return http.Response(
          jsonEncode([listing]),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: const MaterialApp(home: DeadDropScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kangkung'), findsOneWidget);

    await tester.tap(find.text('Reservasi'));
    await tester.pumpAndSettle();
    expect(requestedStatuses, contains('reserved'));
    expect(find.text('Bayam'), findsOneWidget);
    expect(find.text('Kangkung'), findsNothing);

    await tester.tap(find.text('Riwayat klaim'));
    await tester.pumpAndSettle();
    expect(requestedStatuses, contains('claimed'));
    expect(find.text('Jagung'), findsOneWidget);
    expect(find.text('Bayam'), findsNothing);
  });

  testWidgets('guest sees login-to-share button on dead drop screen', (
    tester,
  ) async {
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient(
        (_) async => http.Response(jsonEncode([listingJson]), 200),
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: const MaterialApp(home: DeadDropScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('dd-guest-share-button')), findsOneWidget);
    expect(find.byKey(const Key('dd-create-button')), findsNothing);
  });

  testWidgets('logged-in user can create a listing and see it reloaded', (
    tester,
  ) async {
    final listings = <Map<String, dynamic>>[Map<String, dynamic>.from(listingJson)];
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/auth/login/' &&
            request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'user': {'id': 1, 'username': 'poster'},
              'csrf_token': 'test-csrf-token',
            }),
            200,
          );
        }
        if (request.url.path == '/api/dead-drop/listings/' &&
            request.method == 'GET') {
          return http.Response(jsonEncode(listings), 200);
        }
        if (request.url.path == '/api/dead-drop/listings/' &&
            request.method == 'POST') {
          final created = <String, dynamic>{
            ...listingJson,
            'id': 2,
            'food_name': 'Nasi Uduk',
            'pickup_location': 'Kutek Depok',
            'owner': 'poster',
          };
          listings.insert(0, created);
          return http.Response(jsonEncode(created), 201);
        }
        return http.Response('{}', 404);
      }),
    );
    await api.login('poster', 'password');

    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: const MaterialApp(home: DeadDropScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('dd-create-button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('dd-form-food-name')),
      'Nasi Uduk',
    );
    await tester.enterText(
      find.byKey(const Key('dd-form-description')),
      'Masih hangat',
    );
    await tester.enterText(
      find.byKey(const Key('dd-form-pickup-location')),
      'Kutek Depok',
    );
    await tester.enterText(
      find.byKey(const Key('dd-form-pickup-notes')),
      'Depan gerbang',
    );
    await tester.enterText(
      find.byKey(const Key('dd-form-latitude')),
      '-6.364512',
    );
    await tester.enterText(
      find.byKey(const Key('dd-form-longitude')),
      '106.828689',
    );
    await tester.ensureVisible(find.byKey(const Key('dd-form-submit')));
    await tester.tap(find.byKey(const Key('dd-form-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Nasi Uduk'), findsOneWidget);
    expect(find.text('Kutek Depok'), findsOneWidget);
  });

  testWidgets(
    'shows OpenStreetMap on available and reserved tabs and hides it on claimed',
    (tester) async {
      final api = ApiClient(
        baseUrl: 'https://example.test',
        httpClient: MockClient((request) async {
          if (request.url.path == '/api/dead-drop/listings/1/') {
            return http.Response(jsonEncode(listingJson), 200);
          }
          final status = request.url.queryParameters['status'];
          final listing = Map<String, dynamic>.from(listingJson);
          if (status == 'reserved') {
            listing['status'] = 'reserved';
            listing['status_label'] = 'Reserved';
          } else if (status == 'claimed') {
            listing['status'] = 'claimed';
            listing['status_label'] = 'Claimed';
          }
          return http.Response(jsonEncode([listing]), 200);
        }),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<ApiClient>.value(
          value: api,
          child: MaterialApp(
            home: DeadDropScreen(tileProvider: _FakeTileProvider()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('dead-drop-map-card')), findsOneWidget);
      expect(find.byKey(const Key('dd-map-marker-1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('dd-map-marker-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dd-map-popup')), findsOneWidget);

      await tester.tap(find.byKey(const Key('dd-map-popup-detail')));
      await tester.pumpAndSettle();
      expect(find.text('Detail makanan'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reservasi'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dead-drop-map-card')), findsOneWidget);
      expect(find.text('Titik penjemputan reservasi'), findsOneWidget);

      await tester.tap(find.text('Riwayat klaim'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dead-drop-map-card')), findsNothing);
    },
  );
}
