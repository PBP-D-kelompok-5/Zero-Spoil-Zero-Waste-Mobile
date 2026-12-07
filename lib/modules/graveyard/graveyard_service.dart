import '../../core/api_client.dart';
import 'models/graveyard_analytics.dart';
import 'models/graveyard_choices.dart';
import 'models/graveyard_draft.dart';
import 'models/graveyard_item.dart';

/// Pemanggilan web service The Graveyard (`/api/graveyard/`, lihat docs/API_MOBILE.md
/// di repo Django). Urusan HTTP, cookie session, CSRF, dan parsing error dikelola [ApiClient].
class GraveyardService {
  const GraveyardService(this._api);

  final ApiClient _api;

  static const _base = '/api/graveyard';

  Future<List<GraveyardItem>> fetchItems({
    String? category,
    String? reason,
    String? query,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    final params = <String, dynamic>{};
    final trimmedQuery = query?.trim() ?? '';
    if (trimmedQuery.isNotEmpty) params['q'] = trimmedQuery;
    if (category != null && category.isNotEmpty) params['category'] = category;
    if (reason != null && reason.isNotEmpty) params['reason'] = reason;
    if (dateFrom != null) params['date_from'] = formatIsoDate(dateFrom);
    if (dateTo != null) params['date_to'] = formatIsoDate(dateTo);

    final data = await _api.get(
      '$_base/items/',
      query: params.isEmpty ? null : params,
    );
    if (data is! List) {
      throw const ApiException(0, 'Format respons server tidak valid.');
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(GraveyardItem.fromJson)
        .toList();
  }

  Future<GraveyardItem> fetchItem(int id) async =>
      _parseItem(await _api.get('$_base/items/$id/'));

  Future<GraveyardItem> createItem(GraveyardItemDraft draft) async =>
      _parseItem(await _api.post('$_base/items/', draft.toJson()));

  Future<GraveyardItem> updateItem(int id, GraveyardItemDraft draft) async =>
      _parseItem(await _api.put('$_base/items/$id/', draft.toJson()));

  Future<void> deleteItem(int id) async {
    await _api.delete('$_base/items/$id/');
  }

  Future<GraveyardAnalyticsResponse> fetchAnalytics() async {
    final data = await _api.get('$_base/analytics/');
    if (data is! Map<String, dynamic>) {
      throw const ApiException(0, 'Format respons analitik tidak valid.');
    }
    return GraveyardAnalyticsResponse.fromJson(data);
  }

  Future<GraveyardItem> moveFromDeathClock(
    int pantryItemId,
    GraveyardMoveDraft draft,
  ) async =>
      _parseItem(
        await _api.post('$_base/move/$pantryItemId/', draft.toJson()),
      );

  static GraveyardItem _parseItem(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw const ApiException(0, 'Format respons item tidak valid.');
    }
    return GraveyardItem.fromJson(data);
  }
}

/// Pesan error ramah pengguna untuk SnackBar dan banner di modul Graveyard.
String graveyardErrorText(Object error) {
  if (error is ApiException) {
    if (error.statusCode == 429) {
      return 'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.';
    }
    return error.message;
  }
  return 'Terjadi kesalahan. Coba lagi.';
}
