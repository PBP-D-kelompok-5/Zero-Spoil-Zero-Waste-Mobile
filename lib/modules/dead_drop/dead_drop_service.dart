import '../../core/api_client.dart';
import 'models/dead_drop_summary.dart';
import 'models/food_listing.dart';
import 'models/food_listing_draft.dart';
import 'models/geocode_result.dart';

class DeadDropService {
  const DeadDropService(this._api);

  final ApiClient _api;

  Future<List<FoodListing>> fetchListings({String? status}) async {
    final data = await _api.get(
      '/api/dead-drop/listings/',
      query: {'status': status},
    );

    return FoodListing.listFromJson(data);
  }

  Future<FoodListing> fetchListing(int id) async {
    final data = await _api.get('/api/dead-drop/listings/$id/');

    return _listingFromResponse(data);
  }

  Future<FoodListing> createListing(FoodListingDraft draft) async {
    final data = await _api.post('/api/dead-drop/listings/', draft.toJson());

    return _listingFromResponse(data);
  }

  Future<FoodListing> updateListing(int id, FoodListingDraft draft) async {
    final data = await _api.put('/api/dead-drop/listings/$id/', draft.toJson());

    return _listingFromResponse(data);
  }

  Future<void> deleteListing(int id) async {
    await _api.delete('/api/dead-drop/listings/$id/');
  }

  Future<FoodListing> reserveListing(int id) async {
    final data = await _api.post('/api/dead-drop/listings/$id/reserve/');

    return _listingFromResponse(data);
  }

  Future<FoodListing> cancelReservation(int id) async {
    final data = await _api.post('/api/dead-drop/listings/$id/cancel/');

    return _listingFromResponse(data);
  }

  Future<FoodListing> claimListing(int id) async {
    final data = await _api.post('/api/dead-drop/listings/$id/claim/');

    return _listingFromResponse(data);
  }

  Future<GeocodeResult> geocodeLocation(String query) async {
    final data = await _api.get(
      '/api/dead-drop/geocode/',
      query: {'q': query.trim()},
    );

    if (data is! Map<String, dynamic>) {
      throw const FormatException('Expected a geocode result object.');
    }

    return GeocodeResult.fromJson(data);
  }

  Future<GeocodeResult> reverseGeocodeLocation(
    double latitude,
    double longitude,
  ) async {
    final data = await _api.get(
      '/api/dead-drop/reverse-geocode/',
      query: {
        'lat': latitude.toStringAsFixed(6),
        'lon': longitude.toStringAsFixed(6),
      },
    );

    if (data is! Map<String, dynamic>) {
      throw const FormatException('Expected a reverse geocode result object.');
    }

    return GeocodeResult.fromJson(data);
  }

  Future<DeadDropSummary> fetchSummary() async {
    final data = await _api.get('/api/dead-drop/summary/');

    if (data is! Map<String, dynamic>) {
      throw const FormatException('Expected a summary object.');
    }

    return DeadDropSummary.fromJson(data);
  }

  FoodListing _listingFromResponse(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Expected a food listing object.');
    }

    return FoodListing.fromJson(data);
  }
}
