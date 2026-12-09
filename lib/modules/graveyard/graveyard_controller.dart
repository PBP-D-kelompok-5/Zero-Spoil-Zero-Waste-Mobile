import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import 'graveyard_service.dart';
import 'models/graveyard_analytics.dart';
import 'models/graveyard_item.dart';

/// Ringkasan hasil eksekusi penghapusan massal (batch delete).
class BatchDeleteResult {
  const BatchDeleteResult({
    required this.deletedCount,
    required this.failedCount,
    this.errorMessage,
  });

  final int deletedCount;
  final int failedCount;
  final String? errorMessage;

  bool get allSucceeded => failedCount == 0;
}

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
  bool _batchDeleting = false;
  bool _selectionMode = false;
  final Set<int> _selectedIds = <int>{};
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
  bool get batchDeleting => _batchDeleting;
  bool get selectionMode => _selectionMode;
  Set<int> get selectedIds => Set.unmodifiable(_selectedIds);
  int get selectedCount => _selectedIds.length;
  bool get allVisibleSelected =>
      _items.isNotEmpty && _items.every((item) => _selectedIds.contains(item.id));
  bool isSelected(int id) => _selectedIds.contains(id);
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
      final visibleIds = parsed.map((e) => e.id).toSet();
      _selectedIds.removeWhere((id) => !visibleIds.contains(id));
      if (parsed.isEmpty) _selectionMode = false;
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
    _batchDeleting = false;
    _selectionMode = false;
    _selectedIds.clear();
    _error = null;
    _isOfflineCache = false;
    _safeNotify();
  }

  void enterSelectionMode({int? initialItemId}) {
    if (_items.isEmpty) return;
    _selectionMode = true;
    if (initialItemId != null && _items.any((item) => item.id == initialItemId)) {
      _selectedIds.add(initialItemId);
    }
    _safeNotify();
  }

  void exitSelectionMode() {
    if (!_selectionMode && _selectedIds.isEmpty) return;
    _selectionMode = false;
    _selectedIds.clear();
    _safeNotify();
  }

  void toggleItemSelection(int id) {
    if (!_selectionMode) {
      enterSelectionMode(initialItemId: id);
      return;
    }
    if (_selectedIds.contains(id)) {
      _selectedIds.remove(id);
    } else {
      _selectedIds.add(id);
    }
    _safeNotify();
  }

  void toggleSelectAllVisible() {
    if (_items.isEmpty) return;
    if (allVisibleSelected) {
      _selectedIds.clear();
    } else {
      _selectedIds
        ..clear()
        ..addAll(_items.map((item) => item.id));
    }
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

  /// Menghapus seluruh item yang dicentang secara optimistis dan memanggil `DELETE`
  /// berurutan untuk masing-masing item. Item yang gagal dihapus otomatis dikembalikan.
  Future<BatchDeleteResult> deleteSelectedOptimistic() async {
    final targets = <(int index, GraveyardItem item)>[];
    for (var i = 0; i < _items.length; i++) {
      if (_selectedIds.contains(_items[i].id)) {
        targets.add((i, _items[i]));
      }
    }
    if (targets.isEmpty) {
      exitSelectionMode();
      return const BatchDeleteResult(deletedCount: 0, failedCount: 0);
    }

    final targetIds = targets.map((entry) => entry.$2.id).toSet();
    final previousCache = List.of(_lastSuccessfulItems);

    _items = _items.where((item) => !targetIds.contains(item.id)).toList();
    _lastSuccessfulItems =
        _lastSuccessfulItems.where((item) => !targetIds.contains(item.id)).toList();
    _selectionMode = false;
    _selectedIds.clear();
    _batchDeleting = true;
    _safeNotify();

    var deletedCount = 0;
    final failed = <(int index, GraveyardItem item)>[];
    String? firstError;

    for (final entry in targets) {
      try {
        await _service.deleteItem(entry.$2.id);
        deletedCount++;
      } catch (error) {
        failed.add(entry);
        firstError ??= graveyardErrorText(error);
      }
    }

    if (failed.isNotEmpty) {
      final restored = List.of(_items);
      for (final (originalIndex, item) in failed) {
        if (!restored.any((existing) => existing.id == item.id)) {
          restored.insert(originalIndex.clamp(0, restored.length), item);
        }
      }
      _items = restored;
      final failedIds = failed.map((e) => e.$2.id).toSet();
      final succeededIds = targetIds.difference(failedIds);
      _lastSuccessfulItems = previousCache
          .where((item) => !succeededIds.contains(item.id))
          .toList();
    }

    if (deletedCount > 0) {
      unawaited(fetchAnalytics());
    }

    _batchDeleting = false;
    _safeNotify();
    return BatchDeleteResult(
      deletedCount: deletedCount,
      failedCount: failed.length,
      errorMessage: firstError,
    );
  }
}
