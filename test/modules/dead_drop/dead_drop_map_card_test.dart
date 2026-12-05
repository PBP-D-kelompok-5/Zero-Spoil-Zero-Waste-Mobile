import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/dead_drop/models/food_listing.dart';
import 'package:zero_spoil_zero_waste_mobile/modules/dead_drop/widgets/dead_drop_map_card.dart';

class _FakeTileProvider extends TileProvider {
  static final Uint8List _transparentPng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
  );

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return MemoryImage(_transparentPng);
  }
}

FoodListing _makeListing({
  required int id,
  required String name,
  required String location,
  required double latitude,
  required double longitude,
  String status = 'available',
}) {
  return FoodListing(
    id: id,
    foodName: name,
    description: 'Masih segar',
    pickupLocation: location,
    pickupTime: DateTime.utc(2026, 12, 10, 12, 0),
    pickupNotes: 'Depan gerbang',
    latitude: latitude,
    longitude: longitude,
    status: status,
    statusLabel: status == 'reserved' ? 'Reserved' : 'Available',
    owner: 'poster',
    createdAt: DateTime.utc(2026, 12, 5, 10, 0),
    updatedAt: DateTime.utc(2026, 12, 5, 10, 0),
  );
}

void main() {
  testWidgets(
    'renders valid markers, skips invalid coordinates, and handles marker popup',
    (tester) async {
      FoodListing? opened;
      final validListing = _makeListing(
        id: 1,
        name: 'Kangkung',
        location: 'Asrama UI',
        latitude: -6.34835,
        longitude: 106.829771,
      );
      final invalidListing = _makeListing(
        id: 2,
        name: 'Koordinat Rusak',
        location: 'Entah',
        latitude: 999.0,
        longitude: 106.829771,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DeadDropMapCard(
              status: 'available',
              listings: [validListing, invalidListing],
              tileProvider: _FakeTileProvider(),
              onSelectListing: (listing) => opened = listing,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lokasi pengambilan'), findsOneWidget);
      expect(find.text('OpenStreetMap'), findsOneWidget);
      expect(find.byKey(const Key('dd-map-marker-1')), findsOneWidget);
      expect(find.byKey(const Key('dd-map-marker-2')), findsNothing);
      expect(find.byKey(const Key('dd-map-popup')), findsNothing);

      await tester.tap(find.byKey(const Key('dd-map-marker-1')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('dd-map-popup')), findsOneWidget);
      expect(find.text('Kangkung'), findsOneWidget);
      expect(find.text('Asrama UI'), findsOneWidget);

      await tester.tap(find.byKey(const Key('dd-map-popup-detail')));
      await tester.pumpAndSettle();
      expect(opened?.id, 1);

      await tester.tap(find.byKey(const Key('dd-map-popup-close')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dd-map-popup')), findsNothing);
    },
  );

  testWidgets('displays reserved heading for reserved status', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DeadDropMapCard(
            status: 'reserved',
            listings: const [],
            tileProvider: _FakeTileProvider(),
            onSelectListing: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Titik penjemputan reservasi'), findsOneWidget);
  });
}
