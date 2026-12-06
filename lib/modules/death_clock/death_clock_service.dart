import '../../core/api_client.dart';
import 'models/pantry_item.dart';
import 'models/pantry_item_draft.dart';
import 'models/pantry_summary.dart';

/// Pemanggilan web service Death Clock (`/api/death-clock/`, lihat docs/API_MOBILE.md
/// di repo Django). Halaman cukup memanggil service ini; urusan HTTP, session, CSRF,
/// dan error ada di [ApiClient].
class DeathClockService {
  const DeathClockService(this._api);

  final ApiClient _api;

  static const _base = '/api/death-clock';

  /// Daftar bahan. Tanpa [status], server hanya mengirim bahan aktif (belum diolah).
  Future<List<PantryItem>> fetchItems({
    PantryStatus? status,
    String? category,
    String? storage,
    String? query,
  }) async {
    final data = await _api.get(
      '$_base/items/',
      query: {
        'status': status?.code,
        'category': category,
        'storage': storage,
        'q': query?.trim(),
      },
    );
    return PantryItem.listFromJson(data);
  }

  Future<PantryItem> fetchItem(int id) async =>
      _item(await _api.get('$_base/items/$id/'));

  Future<PantrySummary> fetchSummary() async {
    final data = await _api.get('$_base/summary/');
    return PantrySummary.fromJson(data as Map<String, dynamic>);
  }

  Future<PantryItem> createItem(PantryItemDraft draft) async =>
      _item(await _api.post('$_base/items/', draft.toJson()));

  Future<PantryItem> updateItem(int id, PantryItemDraft draft) async =>
      _item(await _api.put('$_base/items/$id/', draft.toJson()));

  Future<void> deleteItem(int id) async {
    await _api.delete('$_base/items/$id/');
  }

  /// Tandai sudah diolah/dikonsumsi. Aman dipanggil dua kali.
  Future<PantryItem> resurrect(int id) async =>
      _item(await _api.post('$_base/items/$id/resurrect/'));

  /// Kembalikan bahan yang sudah diolah ke inventaris aktif.
  Future<PantryItem> revive(int id) async =>
      _item(await _api.post('$_base/items/$id/revive/'));

  /// Tambah/kurangi jumlah. Server yang menghitung dan menjaga batas 1-9999.
  Future<PantryItem> changeQuantity(int id, int delta) async =>
      _item(await _api.post('$_base/items/$id/quantity/', {'delta': delta}));

  /// Isi 50 bahan contoh. Hanya berhasil bila inventaris masih kosong (selain itu 409).
  Future<int> seedDemo() async {
    final data = await _api.post('$_base/demo-data/') as Map<String, dynamic>;
    return data['created'] as int;
  }

  static PantryItem _item(dynamic data) =>
      PantryItem.fromJson(data as Map<String, dynamic>);
}

/// Pesan error untuk SnackBar di halaman Death Clock.
String deathClockErrorText(Object error) {
  if (error is ApiException) {
    // Pesan 429 bawaan DRF masih bercampur bahasa Inggris.
    if (error.statusCode == 429) {
      return 'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.';
    }
    return error.message;
  }
  return 'Terjadi kesalahan. Coba lagi.';
}
