import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zero_spoil_zero_waste_mobile/core/api_client.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/graveyard/graveyard_service.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/graveyard/models/graveyard_analytics.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/graveyard/models/graveyard_choices.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/graveyard/models/graveyard_draft.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/graveyard/models/graveyard_item.dart';

Map<String, dynamic> _itemJson({
  int id = 10,
  String name = 'Susu UHT',
  String category = 'DAIRY',
  String reason = 'EXPIRED',
  String notes = 'Lupa diminum',
  double estimatedLoss = 18000,
}) =>
    {
      'id': id,
      'name': name,
      'category': category,
      'category_label': 'Produk Olahan Susu',
      'reason': reason,
      'reason_label': 'Sudah melewati tanggal kedaluwarsa',
      'notes': notes,
      'expiry_date': '2026-12-01',
      'disposed_at': '2026-12-05',
      'quantity': 2,
      'unit': 'l',
      'unit_label': 'liter',
      'weight_g': 2000.0,
      'effective_weight_kg': 2.0,
      'estimated_loss': estimatedLoss,
      'estimated_carbon_kg': 16.0,
      'created_at': '2026-12-05T10:00:00+07:00',
      'updated_at': '2026-12-05T10:00:00+07:00',
    };

void main() {
  test('GraveyardChoices memuat daftar enum dan labelFor bekerja', () {
    expect(GraveyardChoices.categories.length, 5);
    expect(GraveyardChoices.reasons.length, 7);
    expect(GraveyardChoices.units.length, 8);
    expect(
      GraveyardChoices.labelFor(GraveyardChoices.reasons, 'FORGOTTEN'),
      'Terlupa di sudut kulkas / rak',
    );
    expect(
      GraveyardChoices.labelFor(GraveyardChoices.units, 'butir'),
      'butir',
    );
    expect(
      GraveyardChoices.labelFor(GraveyardChoices.categories, 'UNKNOWN'),
      'UNKNOWN',
    );
  });

  test('GraveyardItemDraft.fromItem dan toJson memetakan field dengan tepat', () {
    final item = GraveyardItem.fromJson(_itemJson());
    final draft = GraveyardItemDraft.fromItem(item);
    final payload = draft.toJson();

    expect(payload['name'], 'Susu UHT');
    expect(payload['category'], 'DAIRY');
    expect(payload['reason'], 'EXPIRED');
    expect(payload['quantity'], 2);
    expect(payload['unit'], 'l');
    expect(payload['weight_g'], 2000.0);
    expect(payload['estimated_loss'], 18000.0);
    expect(payload['disposed_at'], '2026-12-05');
    expect(payload['expiry_date'], '2026-12-01');
    expect(payload['notes'], 'Lupa diminum');
  });

  test('GraveyardMoveDraft.toJson menyertakan notes hanya bila tidak null', () {
    final withoutNotes = GraveyardMoveDraft(
      reason: 'MOLD',
      estimatedLoss: 12000,
      weightG: 250,
      disposedAt: DateTime(2026, 12, 7),
    );
    expect(withoutNotes.toJson().containsKey('notes'), isFalse);
    expect(withoutNotes.toJson()['disposed_at'], '2026-12-07');

    final withNotes = GraveyardMoveDraft(
      reason: 'FORGOTTEN',
      notes: '  Di rak belakang  ',
      disposedAt: DateTime(2026, 12, 7),
    );
    expect(withNotes.toJson()['notes'], 'Di rak belakang');
  });

  test('GraveyardAnalyticsResponse.fromJson mem-parsing metrik dan slide wrapped',
      () {
    final parsed = GraveyardAnalyticsResponse.fromJson({
      'analytics': {
        'total_this_month': 3,
        'loss_this_month': 45000.0,
        'weight_this_month_kg': 1.5,
        'top_category': {'code': 'DAIRY', 'label': 'Produk Olahan Susu', 'count': 2},
        'top_reason': {'code': 'EXPIRED', 'label': 'Kedaluwarsa', 'count': 2},
        'total_items': 5,
        'total_loss': 75000.0,
        'total_weight_kg': 2.5,
        'total_carbon_kg': 12.5,
        'month_name': 'Desember 2026',
        'category_breakdown': [
          {'code': 'DAIRY', 'label': 'Produk Olahan Susu', 'count': 2},
        ],
      },
      'wrapped': [
        {
          'tag': 'PENYESALAN DOMPET',
          'headline': 'Uang yang Menguap Jadi Abu',
          'detail': 'Setara 5 porsi ayam geprek',
          'tone': 'blood',
          'stat_value': 'Rp 75.000',
          'stat_label': 'Uang yang melayang',
          'author': 'Dompet Mahasiswa',
          'is_quote': true,
        },
      ],
    });

    expect(parsed.analytics.totalThisMonth, 3);
    expect(parsed.analytics.lossThisMonth, 45000.0);
    expect(parsed.analytics.topCategory?.code, 'DAIRY');
    expect(parsed.analytics.topReason?.count, 2);
    expect(parsed.analytics.monthName, 'Desember 2026');
    expect(parsed.analytics.categoryBreakdown.length, 1);
    expect(parsed.wrapped.length, 1);
    expect(parsed.wrapped.first.isQuote, isTrue);
    expect(parsed.wrapped.first.statValue, 'Rp 75.000');
  });

  test('GraveyardService menjalankan seluruh endpoint dan graveyardErrorText menangani 429',
      () async {
    final capturedRequests = <http.Request>[];
    final api = ApiClient(
      baseUrl: 'https://pws.example',
      httpClient: MockClient((request) async {
        capturedRequests.add(request);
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
        if (request.url.path == '/api/graveyard/items/' && request.method == 'GET') {
          return http.Response(jsonEncode([_itemJson()]), 200);
        }
        if (request.url.path == '/api/graveyard/items/' && request.method == 'POST') {
          return http.Response(jsonEncode(_itemJson(id: 11, name: 'Roti')), 201);
        }
        if (request.url.path == '/api/graveyard/items/11/' && request.method == 'PUT') {
          return http.Response(jsonEncode(_itemJson(id: 11, name: 'Roti Tawar')), 200);
        }
        if (request.url.path == '/api/graveyard/items/11/' && request.method == 'DELETE') {
          return http.Response('', 204);
        }
        if (request.url.path == '/api/graveyard/analytics/') {
          return http.Response(
            jsonEncode({'analytics': {'total_items': 1}, 'wrapped': []}),
            200,
          );
        }
        if (request.url.path == '/api/graveyard/move/99/' && request.method == 'POST') {
          return http.Response(jsonEncode(_itemJson(id: 12, name: 'Bayam')), 201);
        }
        return http.Response('{}', 404);
      }),
    );
    await api.login('adam', 'pw');
    final service = GraveyardService(api);

    final items = await service.fetchItems(
      category: 'DAIRY',
      reason: 'EXPIRED',
      query: ' susu ',
      dateFrom: DateTime(2026, 12, 1),
      dateTo: DateTime(2026, 12, 7),
    );
    expect(items.single.id, 10);
    final fetchReq = capturedRequests.last;
    expect(fetchReq.url.queryParameters, {
      'q': 'susu',
      'category': 'DAIRY',
      'reason': 'EXPIRED',
      'date_from': '2026-12-01',
      'date_to': '2026-12-07',
    });

    final created = await service.createItem(GraveyardItemDraft(name: 'Roti'));
    expect(created.id, 11);
    final updated = await service.updateItem(11, GraveyardItemDraft(name: 'Roti Tawar'));
    expect(updated.name, 'Roti Tawar');
    await service.deleteItem(11);
    final ana = await service.fetchAnalytics();
    expect(ana.analytics.totalItems, 1);
    final moved = await service.moveFromDeathClock(99, GraveyardMoveDraft());
    expect(moved.name, 'Bayam');

    expect(
      graveyardErrorText(const ApiException(429, 'Too many requests')),
      'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.',
    );
    expect(
      graveyardErrorText(const ApiException(400, 'Input tidak valid')),
      'Input tidak valid',
    );
  });
}
