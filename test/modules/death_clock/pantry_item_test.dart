import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/death_clock/models/dates.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/death_clock/models/pantry_choices.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/death_clock/models/pantry_item.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/death_clock/models/pantry_item_draft.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/death_clock/models/pantry_summary.dart';
import 'package:zero_spoil_zero_waste_mobile/theme/app_theme.dart';

import 'fixtures.dart';

void main() {
  test('PantryItem.listFromJson membaca JSON dari serializer Django', () {
    final items = PantryItem.listFromJson(jsonDecode(pantryItemsJson));

    expect(items, hasLength(4));
    expect(items.map((item) => item.status), [
      PantryStatus.flatlining,
      PantryStatus.critical,
      PantryStatus.stable,
      PantryStatus.resurrected,
    ]);

    final susu = items[1];
    expect(susu.name, 'Susu UHT');
    expect(susu.quantityLabel, '2 liter');
    expect(susu.categoryLabel, 'Produk Olahan Susu');
    expect(susu.daysLeft, 2);
    expect(susu.notes, 'Buka segel kemarin');
    expect(susu.resurrectedAt, isNull);
    expect(susu.createdAt, isNotNull);

    final beras = items[2];
    expect(beras.expiryIsEstimate, isTrue);
    expect(beras.storageLabel, 'Rak dapur');

    final kaldu = items[3];
    expect(kaldu.isResurrected, isTrue);
    expect(kaldu.resurrectedAt, isNotNull);
  });

  test('PantryStatus sama dengan kode dan warna di situs', () {
    expect(PantryStatus.fromCode('CRITICAL'), PantryStatus.critical);
    expect(PantryStatus.critical.tone, PnTone.ember);
    expect(PantryStatus.flatlining.tone, PnTone.blood);
    expect(PantryStatus.resurrected.code, 'RESURRECTED');
  });

  test('PantrySummary membaca GET summary/', () {
    final summary = PantrySummary.fromJson({
      'counts': {
        'FLATLINING': 2,
        'CRITICAL': 1,
        'STABLE': 4,
        'RESURRECTED': 3,
        'ACTIVE': 7,
      },
      'critical_days': 3,
    });
    expect(summary.count(PantryStatus.flatlining), 2);
    expect(summary.count(PantryStatus.resurrected), 3);
    expect(summary.active, 7);
    expect(summary.criticalDays, 3);
  });

  test('draft baru memakai bawaan Django dan kedaluwarsa kosong', () {
    final draft = PantryItemDraft(name: '  Bayam ');
    final today = dateOnly(DateTime.now());
    expect(draft.autoExpiry, isTrue);
    expect(draft.toJson(), {
      'name': 'Bayam',
      'category': 'OTHER',
      'quantity': 1,
      'unit': 'pcs',
      'storage': 'FRIDGE',
      'purchase_date': apiDate(today),
      'expiry_date': null,
      'notes': '',
    });
  });

  test('draft dari bahan: tanggal perkiraan dikosongkan, tanggal kemasan dipertahankan', () {
    final items = PantryItem.listFromJson(jsonDecode(pantryItemsJson));
    final beras = PantryItemDraft.fromItem(items[2]);
    expect(beras.autoExpiry, isTrue);
    expect(beras.toJson()['purchase_date'], '2026-11-07');

    final susu = PantryItemDraft.fromItem(items[1]);
    expect(susu.toJson()['expiry_date'], '2026-11-19');
    expect(susu.toJson()['notes'], 'Buka segel kemarin');
  });

  test('format tanggal', () {
    expect(apiDate(DateTime(2026, 1, 5)), '2026-01-05');
    expect(displayDate(DateTime(2026, 12, 9)), '9 Des 2026');
    expect(displayDateTime(DateTime(2026, 11, 24, 7, 5)), '24 Nov 2026, 07.05');
  });

  test('label pilihan sama dengan Django', () {
    expect(PantryChoices.labelOf(PantryChoices.units, 'pack'), 'bungkus');
    expect(
      PantryChoices.labelOf(PantryChoices.storages, 'PANTRY'),
      'Rak dapur',
    );
    expect(PantryChoices.labelOf(PantryChoices.categories, 'XYZ'), 'XYZ');
  });
}
