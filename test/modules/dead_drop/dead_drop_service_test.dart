import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:zero_spoil_zero_waste_mobile/core/api_client.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/dead_drop/dead_drop_service.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/dead_drop/models/food_listing_draft.dart';

const _listingJson = {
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
  test(
    'fetchListings requests the list endpoint and parses its response',
    () async {
      final api = ApiClient(
        baseUrl: 'https://example.test',
        httpClient: MockClient(
          (_) async => http.Response(jsonEncode([_listingJson]), 200),
        ),
      );
      final service = DeadDropService(api);

      final listings = await service.fetchListings(status: 'available');

      expect(listings, hasLength(1));
      expect(listings.first.foodName, 'Kangkung');
    },
  );

  test(
    'fetchListing requests the detail endpoint and parses its response',
    () async {
      final api = ApiClient(
        baseUrl: 'https://example.test',
        httpClient: MockClient((request) async {
          expect(request.url.path, '/api/dead-drop/listings/1/');
          return http.Response(jsonEncode(_listingJson), 200);
        }),
      );
      final service = DeadDropService(api);

      final listing = await service.fetchListing(1);

      expect(listing.id, 1);
      expect(listing.foodName, 'Kangkung');
    },
  );

  test('reserveListing posts to the listing reserve endpoint', () async {
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/dead-drop/listings/1/reserve/');
        return http.Response(
          jsonEncode({
            ..._listingJson,
            'status': 'reserved',
            'reserved_by': 'reserver',
          }),
          200,
        );
      }),
    );

    final listing = await DeadDropService(api).reserveListing(1);

    expect(listing.status, 'reserved');
    expect(listing.reservedBy, 'reserver');
  });

  test('cancelReservation posts to the listing cancel endpoint', () async {
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/dead-drop/listings/1/cancel/');
        return http.Response(
          jsonEncode({
            ..._listingJson,
            'status': 'available',
            'reserved_by': null,
          }),
          200,
        );
      }),
    );

    final listing = await DeadDropService(api).cancelReservation(1);

    expect(listing.status, 'available');
    expect(listing.reservedBy, isNull);
  });

  test('claimListing posts to the listing claim endpoint', () async {
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/dead-drop/listings/1/claim/');
        return http.Response(
          jsonEncode({
            ..._listingJson,
            'status': 'claimed',
            'status_label': 'Claimed',
            'reserved_by': 'reserver',
            'claimed_at': '2026-11-27T21:15:00+07:00',
          }),
          200,
        );
      }),
    );

    final listing = await DeadDropService(api).claimListing(1);

    expect(listing.status, 'claimed');
    expect(listing.reservedBy, 'reserver');
    expect(listing.claimedAt, isNotNull);
  });

  test('createListing posts the draft payload to listings endpoint', () async {
    late Map<String, dynamic> sentBody;
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/dead-drop/listings/');
        sentBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({..._listingJson, 'id': 2, 'food_name': 'Nasi Uduk'}),
          201,
        );
      }),
    );

    final draft = FoodListingDraft(
      foodName: '  Nasi Uduk ',
      description: 'Masih hangat',
      pickupLocation: 'Kutek Depok',
      pickupTime: DateTime.utc(2026, 12, 10, 12, 0),
      pickupNotes: 'Depan gerbang',
      latitude: -6.364512,
      longitude: 106.828689,
    );

    final created = await DeadDropService(api).createListing(draft);

    expect(sentBody['food_name'], 'Nasi Uduk');
    expect(sentBody['latitude'], -6.364512);
    expect(sentBody['longitude'], 106.828689);
    expect(created.id, 2);
    expect(created.foodName, 'Nasi Uduk');
  });

  test('updateListing puts the draft payload to detail endpoint', () async {
    late Map<String, dynamic> sentBody;
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        expect(request.method, 'PUT');
        expect(request.url.path, '/api/dead-drop/listings/1/');
        sentBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({..._listingJson, 'food_name': 'Bayam Organik'}),
          200,
        );
      }),
    );

    final draft = FoodListingDraft(
      foodName: 'Bayam Organik',
      description: 'Masih segar',
      pickupLocation: 'Asrama UI',
      pickupTime: DateTime.utc(2026, 12, 10, 12, 0),
      pickupNotes: 'Depan gerbang',
      latitude: -6.34835,
      longitude: 106.829771,
    );

    final updated = await DeadDropService(api).updateListing(1, draft);

    expect(sentBody['food_name'], 'Bayam Organik');
    expect(updated.foodName, 'Bayam Organik');
  });

  test('deleteListing sends DELETE to the listing detail endpoint', () async {
    var deleted = false;
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        expect(request.method, 'DELETE');
        expect(request.url.path, '/api/dead-drop/listings/1/');
        deleted = true;
        return http.Response('', 204);
      }),
    );

    await DeadDropService(api).deleteListing(1);

    expect(deleted, isTrue);
  });

  test('geocodeLocation requests geocode endpoint and parses result', () async {
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/dead-drop/geocode/');
        expect(request.url.queryParameters['q'], 'Asrama UI');
        return http.Response(
          jsonEncode({
            'latitude': -6.34835,
            'longitude': 106.829771,
            'display_name': 'Asrama UI, Depok',
          }),
          200,
        );
      }),
    );

    final result = await DeadDropService(api).geocodeLocation('  Asrama UI ');

    expect(result.latitude, -6.34835);
    expect(result.longitude, 106.829771);
    expect(result.displayName, 'Asrama UI, Depok');
  });

  test(
    'reverseGeocodeLocation requests reverse-geocode endpoint and parses result',
    () async {
      final api = ApiClient(
        baseUrl: 'https://example.test',
        httpClient: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/dead-drop/reverse-geocode/');
          expect(request.url.queryParameters['lat'], '-6.348350');
          expect(request.url.queryParameters['lon'], '106.829771');
          return http.Response(
            jsonEncode({
              'latitude': -6.34835,
              'longitude': 106.829771,
              'display_name': 'Asrama UI, Depok',
            }),
            200,
          );
        }),
      );

      final result = await DeadDropService(
        api,
      ).reverseGeocodeLocation(-6.34835, 106.829771);

      expect(result.latitude, -6.34835);
      expect(result.longitude, 106.829771);
      expect(result.displayName, 'Asrama UI, Depok');
    },
  );

  test('fetchSummary requests summary endpoint and parses counts', () async {
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/dead-drop/summary/');
        return http.Response(
          jsonEncode({
            'counts': {'available': 3, 'reserved': 1, 'claimed': 2},
          }),
          200,
        );
      }),
    );

    final summary = await DeadDropService(api).fetchSummary();

    expect(summary.available, 3);
    expect(summary.reserved, 1);
    expect(summary.claimed, 2);
    expect(summary.countFor('reserved'), 1);
  });
}
