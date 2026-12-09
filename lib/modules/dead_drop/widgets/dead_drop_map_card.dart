import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../theme/app_theme.dart';
import '../models/food_listing.dart';

class DeadDropMapCard extends StatefulWidget {
  const DeadDropMapCard({
    super.key,
    required this.status,
    required this.listings,
    required this.onSelectListing,
    this.tileProvider,
  });

  final String status;
  final List<FoodListing> listings;
  final ValueChanged<FoodListing> onSelectListing;
  final TileProvider? tileProvider;

  static const defaultCenter = LatLng(-6.2, 106.816666);
  static const defaultZoom = 12.0;
  static const maxFitZoom = 15.0;

  static bool hasValidCoordinates(FoodListing listing) {
    return listing.latitude.isFinite &&
        listing.longitude.isFinite &&
        listing.latitude >= -90 &&
        listing.latitude <= 90 &&
        listing.longitude >= -180 &&
        listing.longitude <= 180;
  }

  @override
  State<DeadDropMapCard> createState() => _DeadDropMapCardState();
}

class _DeadDropMapCardState extends State<DeadDropMapCard> {
  FoodListing? _selectedListing;

  @override
  void didUpdateWidget(covariant DeadDropMapCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final selected = _selectedListing;
    if (selected == null) return;
    final stillPresent = widget.listings.where((item) => item.id == selected.id);
    if (stillPresent.isEmpty) {
      _selectedListing = null;
    } else {
      _selectedListing = stillPresent.first;
    }
  }

  MapOptions _buildMapOptions(List<FoodListing> validListings) {
    if (validListings.isEmpty) {
      return const MapOptions(
        initialCenter: DeadDropMapCard.defaultCenter,
        initialZoom: DeadDropMapCard.defaultZoom,
      );
    }

    final points = validListings
        .map((listing) => LatLng(listing.latitude, listing.longitude))
        .toList();
    final bounds = LatLngBounds.fromPoints(points);
    final singlePoint =
        bounds.north == bounds.south && bounds.east == bounds.west;

    if (singlePoint) {
      return MapOptions(
        initialCenter: points.first,
        initialZoom: DeadDropMapCard.maxFitZoom,
      );
    }

    return MapOptions(
      initialCameraFit: CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.all(24),
        maxZoom: DeadDropMapCard.maxFitZoom,
      ),
    );
  }

  String _cameraSignature(List<FoodListing> validListings) {
    final coords = validListings
        .map((item) => '${item.id}:${item.latitude},${item.longitude}')
        .join('|');
    return '${widget.status}:$coords';
  }

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final theme = Theme.of(context);
    final validListings = widget.listings
        .where(DeadDropMapCard.hasValidCoordinates)
        .toList();
    final isReserved = widget.status == 'reserved';
    final heading = isReserved
        ? 'Titik penjemputan reservasi'
        : 'Lokasi pengambilan';
    final markerColor = isReserved ? palette.ember : palette.ecto;

    return Card(
      key: const Key('dead-drop-map-card'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PETA KOMUNITAS',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: palette.ember,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(heading, style: theme.textTheme.titleLarge?.copyWith(fontSize: 18)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: palette.frost.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: palette.frost, width: 1.5),
                  ),
                  child: Text(
                    'OpenStreetMap',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.frost,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: palette.line, width: 1.5),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: SizedBox(
                  key: const Key('dead-drop-map'),
                  height: 220,
                  child: FlutterMap(
                  key: ValueKey(_cameraSignature(validListings)),
                  options: _buildMapOptions(validListings),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.pantrynecromancer.mobile',
                      tileProvider: widget.tileProvider,
                      tileDisplay: const TileDisplay.instantaneous(),
                    ),
                    MarkerLayer(
                      markers: validListings.map((listing) {
                        final isSelected = _selectedListing?.id == listing.id;
                        return Marker(
                          point: LatLng(listing.latitude, listing.longitude),
                          width: 44,
                          height: 44,
                          child: Semantics(
                            label: listing.foodName,
                            button: true,
                            child: Tooltip(
                              message: listing.foodName,
                              child: GestureDetector(
                                key: Key('dd-map-marker-${listing.id}'),
                                onTap: () {
                                  setState(() => _selectedListing = listing);
                                },
                                child: Icon(
                                  Icons.location_on,
                                  size: isSelected ? 40 : 34,
                                  color: markerColor,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    SimpleAttributionLayer.singleLink(
                      text: '© OpenStreetMap contributors',
                    ),
                  ],
                ),
              ),
            ),
            ),
            if (_selectedListing != null) ...[
              const SizedBox(height: 10),
              Container(
                key: const Key('dd-map-popup'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: markerColor, width: 1.5),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedListing!.foodName,
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _selectedListing!.pickupLocation,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      key: const Key('dd-map-popup-detail'),
                      onPressed: () =>
                          widget.onSelectListing(_selectedListing!),
                      child: const Text('Lihat detail'),
                    ),
                    IconButton(
                      key: const Key('dd-map-popup-close'),
                      tooltip: 'Tutup',
                      onPressed: () => setState(() => _selectedListing = null),
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Pilih penanda pada peta untuk melihat nama makanan dan lokasinya.',
              style: theme.textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
          ],
        ),
      ),
    );
  }
}
