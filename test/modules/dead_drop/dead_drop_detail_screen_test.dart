import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:zero_spoil_zero_waste_mobile/core/api_client.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/dead_drop/dead_drop_detail_screen.dart';

Map<String, dynamic> _listing({
  String status = 'available',
  String statusLabel = 'Available',
  String? reservedBy,
  String? claimedAt,
}) => {
  'id': 1,
  'food_name': 'Kangkung',
  'description': 'Masih segar',
  'pickup_location': 'Asrama UI',
  'pickup_time': '2026-11-27T20:51:00+07:00',
  'pickup_notes': 'Temui saya di gerbang',
  'latitude': -6.34835,
  'longitude': 106.829771,
  'status': status,
  'status_label': statusLabel,
  'owner': 'poster',
  'reserved_by': reservedBy,
  'created_at': '2026-11-20T20:49:35+07:00',
  'updated_at': '2026-11-20T20:49:35+07:00',
  'claimed_at': claimedAt,
};

void main() {
  testWidgets('reserver can reserve and then cancel an available listing', (
    tester,
  ) async {
    var listing = _listing();
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/auth/login/') {
          return http.Response(
            jsonEncode({
              'user': {'id': 2, 'username': 'reserver'},
              'csrf_token': 'test-csrf-token',
            }),
            200,
          );
        }
        if (request.url.path == '/api/dead-drop/listings/1/' &&
            request.method == 'GET') {
          return http.Response(jsonEncode(listing), 200);
        }
        if (request.url.path == '/api/dead-drop/listings/1/reserve/' &&
            request.method == 'POST') {
          listing = _listing(
            status: 'reserved',
            statusLabel: 'Reserved',
            reservedBy: 'reserver',
          );
          return http.Response(jsonEncode(listing), 200);
        }
        if (request.url.path == '/api/dead-drop/listings/1/cancel/' &&
            request.method == 'POST') {
          listing = _listing();
          return http.Response(jsonEncode(listing), 200);
        }
        return http.Response('{}', 404);
      }),
    );
    await api.login('reserver', 'password');

    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: const MaterialApp(home: DeadDropDetailScreen(listingId: 1)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reservasi makanan'));
    await tester.pumpAndSettle();
    expect(find.text('Status: Reserved'), findsOneWidget);
    expect(find.text('Direservasi oleh: reserver'), findsOneWidget);
    expect(find.text('Batalkan reservasi'), findsOneWidget);
    expect(find.text('Tandai diklaim'), findsNothing);
    expect(
      find.text('Reservasi untuk Kangkung berhasil dibuat.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Batalkan reservasi'));
    await tester.pumpAndSettle();
    expect(find.text('Status: Available'), findsOneWidget);
    expect(find.text('Direservasi oleh: reserver'), findsNothing);
    expect(find.text('Reservasi makanan'), findsOneWidget);
  });

  testWidgets('owner cannot reserve their own listing', (tester) async {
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
        if (request.url.path == '/api/dead-drop/listings/1/') {
          return http.Response(jsonEncode(_listing()), 200);
        }
        return http.Response('{}', 404);
      }),
    );
    await api.login('poster', 'password');

    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: const MaterialApp(home: DeadDropDetailScreen(listingId: 1)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Reservasi makanan'), findsNothing);
    expect(find.text('Batalkan reservasi'), findsNothing);
    expect(find.text('Tandai diklaim'), findsNothing);
  });

  testWidgets('owner can claim a reserved listing and see claimed metadata', (
    tester,
  ) async {
    var listing = _listing(
      status: 'reserved',
      statusLabel: 'Reserved',
      reservedBy: 'reserver',
    );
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
        if (request.url.path == '/api/dead-drop/listings/1/' &&
            request.method == 'GET') {
          return http.Response(jsonEncode(listing), 200);
        }
        if (request.url.path == '/api/dead-drop/listings/1/claim/' &&
            request.method == 'POST') {
          listing = _listing(
            status: 'claimed',
            statusLabel: 'Claimed',
            reservedBy: 'reserver',
            claimedAt: '2026-11-27T21:15:00+07:00',
          );
          return http.Response(jsonEncode(listing), 200);
        }
        return http.Response('{}', 404);
      }),
    );
    await api.login('poster', 'password');

    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: const MaterialApp(home: DeadDropDetailScreen(listingId: 1)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Direservasi oleh: reserver'), findsOneWidget);
    expect(find.text('Tandai diklaim'), findsOneWidget);
    expect(find.text('Batalkan reservasi'), findsOneWidget);

    await tester.tap(find.text('Tandai diklaim'));
    await tester.pumpAndSettle();

    expect(find.text('Status: Claimed'), findsOneWidget);
    expect(find.textContaining('Selesai pada:'), findsOneWidget);
    expect(find.text('Tandai diklaim'), findsNothing);
    expect(find.text('Batalkan reservasi'), findsNothing);
    expect(
      find.text('Kangkung berhasil ditandai sebagai sudah diklaim.'),
      findsOneWidget,
    );
  });

  testWidgets('guest reloads listing after logging in from detail screen', (
    tester,
  ) async {
    var detailRequests = 0;
    final api = ApiClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/auth/login/' &&
            request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'user': {'id': 2, 'username': 'reserver'},
              'csrf_token': 'test-csrf-token',
            }),
            200,
          );
        }
        if (request.url.path == '/api/dead-drop/listings/1/' &&
            request.method == 'GET') {
          detailRequests++;
          return http.Response(jsonEncode(_listing()), 200);
        }
        return http.Response('{}', 404);
      }),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ApiClient>.value(
        value: api,
        child: const MaterialApp(home: DeadDropDetailScreen(listingId: 1)),
      ),
    );
    await tester.pumpAndSettle();

    expect(detailRequests, 1);
    expect(find.text('Masuk untuk reservasi'), findsOneWidget);

    await tester.tap(find.text('Masuk untuk reservasi'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('login-username')), 'reserver');
    await tester.enterText(find.byKey(const Key('login-password')), 'password');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(detailRequests, 2);
    expect(find.text('Reservasi makanan'), findsOneWidget);
  });
}
