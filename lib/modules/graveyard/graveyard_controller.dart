import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import 'graveyard_service.dart';
import 'models/graveyard_analytics.dart';
import 'models/graveyard_item.dart';

/// Pengelola state modul The Graveyard berbasis [ChangeNotifier] (`Provider`).
///
/// Menyediakan:
/// - Pencatatan filter aktif (pencarian, kategori, alasan, rentang tanggal) dengan
///   penanganan urutan respons ([_requestSeq]) agar tidak terjadi race condition.
/// - Cache in-memory untuk fallback tampilan saat koneksi terputus (`statusCode == 0`).
/// - Penghapusan optimistis ([deleteItemOptimistic]) dengan rollback otomatis bila gagal.
class GraveyardController extends ChangeNotifier {
  GraveyardController(this._service);

  final GraveyardService _service;

  List<GraveyardItem> _items = const [];
  List<GraveyardItem> _lastSuccessfulItems = const [];
  GraveyardAnalytics? _analytics;
  List<WrappedSlide> _wrappedSlides = const [];

  String _selectedCategory = '';
  String _selectedReason = '';
  String _searchQuery = '';
  DateTime? _dateFrom;
  DateTime? _dateTo;

  bool _loading = false;
  bool _loadingAnalytics = false;
  String? _error;
  bool _isOfflineCache = false;
  bool _disposed = false;
  int _requestSeq = 0;

  List<GraveyardItem> get items => List.unmodifiable(_items);
  GraveyardAnalytics? get analytics => _analytics;
  List<WrappedSlide> get wrappedSlides => List.unmodifiable(_wrappedSlides);

  String get selectedCategory => _selectedCategory;
  String get selectedReason => _selectedReason;
  String get searchQuery => _searchQuery;
  DateTime? get dateFrom => _dateFrom;
  DateTime? get dateTo => _dateTo;

  bool get loading => _loading;
  bool get loadingAnalytics => _loadingAnalytics;
  String? get error => _error;
  bool get isOfflineCache => _isOfflineCache;

  bool get hasActiveFilter =>
      _selectedCategory.isNotEmpty ||
      _selectedReason.isNotEmpty ||
      _searchQuery.trim().isNotEmpty ||
      _dateFrom != null ||
      _dateTo != null;

  int get activeAdvancedFilterCount =>
      (_selectedReason.isNotEmpty ? 1 : 0) +
      (_dateFrom != null || _dateTo != null ? 1 : 0);

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadAll() => Future.wait([fetchItems(), fetchAnalytics()]);

  Future<void> fetchItems() async {
    final seq = ++_requestSeq;
    _loading = true;
    _error = null;
    _isOfflineCache = false;
    _safeNotify();

    try {
      final parsed = await _service.fetchItems(
        category: _selectedCategory,
        reason: _selectedReason,
        query: _searchQuery,
        dateFrom: _dateFrom,
        dateTo: _dateTo,
      );
      if (_disposed || seq != _requestSeq) return;
      _items = parsed;
      _lastSuccessfulItems = List.of(parsed);
      _loading = false;
      _error = null;
      _isOfflineCache = false;
      _safeNotify();
    } catch (error) {
      if (_disposed || seq != _requestSeq) return;
      if (error is ApiException &&
          error.statusCode == 0 &&
          _lastSuccessfulItems.isNotEmpty) {
        _items = List.of(_lastSuccessfulItems);
        _isOfflineCache = true;
        _error = error.message;
      } else {
        _isOfflineCache = false;
        _error = graveyardErrorText(error);
      }
      _loading = false;
      _safeNotify();
    }
  }

  Future<void> fetchAnalytics() async {
    _loadingAnalytics = true;
    _safeNotify();

    try {
      final res = await _service.fetchAnalytics();
      if (_disposed) return;
      _analytics = res.analytics;
      _wrappedSlides = res.wrapped;
    } catch (_) {
      // Degradasi aman: pertahankan data analitik terakhir tanpa menimpa error daftar.
    } finally {
      if (!_disposed) {
        _loadingAnalytics = false;
        _safeNotify();
      }
    }
  }

  void setCategory(String category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    unawaited(fetchItems());
  }

  void setReason(String reason) {
    if (_selectedReason == reason) return;
    _selectedReason = reason;
    unawaited(fetchItems());
  }

  void setSearchQuery(String query) {
    final normalized = query.trim();
    if (_searchQuery == normalized) return;
    _searchQuery = normalized;
    unawaited(fetchItems());
  }

  void setDateRange(DateTime? from, DateTime? to) {
    _dateFrom = from;
    _dateTo = to;
    unawaited(fetchItems());
  }

  void applyAdvancedFilters({
    required String reason,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) {
    var normalizedFrom = dateFrom;
    var normalizedTo = dateTo;
    if (normalizedFrom != null &&
        normalizedTo != null &&
        normalizedFrom.isAfter(normalizedTo)) {
      final tmp = normalizedFrom;
      normalizedFrom = normalizedTo;
      normalizedTo = tmp;
    }
    _selectedReason = reason;
    _dateFrom = normalizedFrom;
    _dateTo = normalizedTo;
    unawaited(fetchItems());
  }

  void resetFilters() {
    _selectedCategory = '';
    _selectedReason = '';
    _searchQuery = '';
    _dateFrom = null;
    _dateTo = null;
    unawaited(fetchItems());
  }

  void clearForLogout() {
    _requestSeq++;
    _items = const [];
    _lastSuccessfulItems = const [];
    _analytics = null;
    _wrappedSlides = const [];
    _selectedCategory = '';
    _selectedReason = '';
    _searchQuery = '';
    _dateFrom = null;
    _dateTo = null;
    _loading = false;
    _loadingAnalytics = false;
    _error = null;
    _isOfflineCache = false;
    _safeNotify();
  }

  void applyCreatedItem(GraveyardItem created) {
    _items = [created, ..._items];
    _lastSuccessfulItems = [created, ..._lastSuccessfulItems];
    _safeNotify();
    unawaited(loadAll());
  }

  void applyUpdatedItem(GraveyardItem updated) {
    _items = [
      for (final item in _items) item.id == updated.id ? updated : item,
    ];
    _lastSuccessfulItems = [
      for (final item in _lastSuccessfulItems)
        item.id == updated.id ? updated : item,
    ];
    _safeNotify();
    unawaited(fetchAnalytics());
  }

  /// Menghapus [target] langsung dari UI (optimistic update) dan memanggil API `DELETE`.
  /// Jika gagal di server, item dikembalikan ke posisi semula lalu melempar error.
  Future<void> deleteItemOptimistic(GraveyardItem target) async {
    final originalIndex = _items.indexWhere((item) => item.id == target.id);
    if (originalIndex == -1) {
      await _service.deleteItem(target.id);
      unawaited(fetchAnalytics());
      return;
    }

    final previousItems = List.of(_items);
    final previousCache = List.of(_lastSuccessfulItems);

    _items = List.of(_items)..removeAt(originalIndex);
    _lastSuccessfulItems =
        _lastSuccessfulItems.where((item) => item.id != target.id).toList();
    _safeNotify();

    try {
      await _service.deleteItem(target.id);
      unawaited(fetchAnalytics());
    } catch (_) {
      final restored = List.of(_items);
      final targetIndex = originalIndex.clamp(0, restored.length);
      if (!restored.any((item) => item.id == target.id)) {
        restored.insert(targetIndex, target);
        _items = restored;
      } else {
        _items = previousItems;
      }
      _lastSuccessfulItems = previousCache;
      _safeNotify();
      rethrow;
    }
  }
}
