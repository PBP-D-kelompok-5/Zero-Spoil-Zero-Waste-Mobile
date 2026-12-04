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
  'claimed_at': null,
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
    expect(find.text('Batalkan reservasi'), findsOneWidget);

    await tester.tap(find.text('Batalkan reservasi'));
    await tester.pumpAndSettle();
    expect(find.text('Status: Available'), findsOneWidget);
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
  });
}
