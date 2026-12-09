import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'models/barcode_product.dart';

/// Layanan pencarian informasi produk berdasarkan barcode kemasan lewat
/// OpenFoodFacts API v2 dengan cache lokal dua lapis (in-memory & SharedPreferences).
class OpenFoodFactsService {
  OpenFoodFactsService({
    http.Client? httpClient,
    Future<SharedPreferences> Function()? prefsProvider,
    this.timeout = const Duration(seconds: 5),
    DateTime Function()? now,
  })  : _http = httpClient ?? http.Client(),
        _prefsProvider = prefsProvider ?? SharedPreferences.getInstance,
        _now = now ?? DateTime.now;

  final http.Client _http;
  final Future<SharedPreferences> Function() _prefsProvider;
  final Duration timeout;
  final DateTime Function() _now;

  static const _cachePrefix = 'off_product_v1_';
  static const _cacheTtl = Duration(days: 30);
  static const _userAgent = 'PantryNecromancerMobile/1.0 (PBP-UI-Kelompok5)';
  static const _fields =
      'product_name,product_name_id,brands,quantity,product_quantity,product_quantity_unit,categories_tags';

  static final Map<String, ({BarcodeProduct product, DateTime cachedAt})>
      _memoryCache = {};

  @visibleForTesting
  static void clearMemoryCache() => _memoryCache.clear();

  /// Membersihkan input barcode menjadi digit saja.
  static String normalizeBarcode(String raw) =>
      raw.replaceAll(RegExp(r'[^0-9]'), '');

  /// Validasi panjang standar barcode ritel (EAN-8, UPC-A, EAN-13, ITF-14).
  static bool isValidBarcode(String normalized) =>
      normalized.length >= 6 && normalized.length <= 14;

  Future<BarcodeLookupResult> lookupBarcode(String rawBarcode) async {
    final barcode = normalizeBarcode(rawBarcode);
    if (!isValidBarcode(barcode)) {
      return BarcodeLookupResult(
        status: BarcodeLookupStatus.invalidBarcode,
        barcode: barcode,
        message: 'Kode barcode harus berupa 6–14 digit angka.',
      );
    }

    final cached = await _readFromCache(barcode);
    if (cached != null) {
      return BarcodeLookupResult(
        status: BarcodeLookupStatus.found,
        barcode: barcode,
        product: cached.copyWith(fromCache: true),
        message: 'Produk ditemukan dari cache lokal.',
      );
    }

    final uri = Uri.https(
      'world.openfoodfacts.org',
      '/api/v2/product/$barcode.json',
      {'fields': _fields},
    );

    try {
      final response = await _http
          .get(uri, headers: const {'User-Agent': _userAgent})
          .timeout(timeout);

      if (response.statusCode == 404) {
        return BarcodeLookupResult(
          status: BarcodeLookupStatus.notFound,
          barcode: barcode,
          message:
              'Barcode $barcode terbaca, namun belum terdaftar di OpenFoodFacts. Silakan lengkapi manual.',
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return BarcodeLookupResult(
          status: BarcodeLookupStatus.networkError,
          barcode: barcode,
          message:
              'Gagal menghubungi OpenFoodFacts (HTTP ${response.statusCode}). Silakan isi manual.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return BarcodeLookupResult(
          status: BarcodeLookupStatus.networkError,
          barcode: barcode,
          message: 'Format respons OpenFoodFacts tidak valid.',
        );
      }

      final apiStatus = decoded['status'];
      final productMap = decoded['product'];
      if (apiStatus == 0 || productMap is! Map<String, dynamic>) {
        return BarcodeLookupResult(
          status: BarcodeLookupStatus.notFound,
          barcode: barcode,
          message:
              'Barcode $barcode terbaca, namun belum terdaftar di OpenFoodFacts. Silakan lengkapi manual.',
        );
      }

      final name = buildProductName(
        productNameId: productMap['product_name_id'] as String?,
        productName: productMap['product_name'] as String?,
        brands: productMap['brands'] as String?,
      );
      if (name.isEmpty) {
        return BarcodeLookupResult(
          status: BarcodeLookupStatus.notFound,
          barcode: barcode,
          message:
              'Data nama produk untuk barcode $barcode belum lengkap. Silakan isi manual.',
        );
      }

      final rawQuantity = (productMap['quantity'] as String?)?.trim();
      final weightAndUnit = parseWeightAndUnit(
        productQuantity: productMap['product_quantity'],
        productQuantityUnit: productMap['product_quantity_unit'] as String?,
        rawQuantity: rawQuantity,
      );
      final category = mapOpenFoodFactsCategory(
        (productMap['categories_tags'] as List?) ?? const [],
      );

      final product = BarcodeProduct(
        barcode: barcode,
        name: name,
        category: category,
        weightG: weightAndUnit.weightG,
        unit: weightAndUnit.unit,
        quantityLabel: rawQuantity?.isNotEmpty == true ? rawQuantity : null,
        fromCache: false,
      );

      await _writeToCache(product);

      return BarcodeLookupResult(
        status: BarcodeLookupStatus.found,
        barcode: barcode,
        product: product,
        message: 'Produk ditemukan di OpenFoodFacts.',
      );
    } on TimeoutException {
      return BarcodeLookupResult(
        status: BarcodeLookupStatus.networkError,
        barcode: barcode,
        message:
            'Koneksi ke OpenFoodFacts habis waktu. Periksa internetmu atau isi manual.',
      );
    } on SocketException {
      return BarcodeLookupResult(
        status: BarcodeLookupStatus.networkError,
        barcode: barcode,
        message:
            'Tidak ada koneksi internet untuk mencari barcode $barcode. Silakan isi manual.',
      );
    } on http.ClientException {
      return BarcodeLookupResult(
        status: BarcodeLookupStatus.networkError,
        barcode: barcode,
        message:
            'Koneksi ke OpenFoodFacts terganggu. Silakan isi manual.',
      );
    } on FormatException {
      return BarcodeLookupResult(
        status: BarcodeLookupStatus.networkError,
        barcode: barcode,
        message: 'Respons OpenFoodFacts tidak dapat dibaca.',
      );
    }
  }

  Future<BarcodeProduct?> _readFromCache(String barcode) async {
    final now = _now();
    final memEntry = _memoryCache[barcode];
    if (memEntry != null) {
      if (now.difference(memEntry.cachedAt) <= _cacheTtl) {
        return memEntry.product;
      }
      _memoryCache.remove(barcode);
    }

    try {
      final prefs = await _prefsProvider();
      final raw = prefs.getString('$_cachePrefix$barcode');
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final cachedMillis = decoded['cached_at'];
      if (cachedMillis is! int) return null;
      final cachedAt = DateTime.fromMillisecondsSinceEpoch(cachedMillis);
      if (now.difference(cachedAt) > _cacheTtl) {
        await prefs.remove('$_cachePrefix$barcode');
        return null;
      }
      final productJson = decoded['product'];
      if (productJson is! Map<String, dynamic>) return null;
      final product = BarcodeProduct.fromJson(productJson, fromCache: true);
      if (product.name.isEmpty) return null;
      _memoryCache[barcode] = (product: product, cachedAt: cachedAt);
      return product;
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeToCache(BarcodeProduct product) async {
    final now = _now();
    _memoryCache[product.barcode] = (product: product, cachedAt: now);
    try {
      final prefs = await _prefsProvider();
      await prefs.setString(
        '$_cachePrefix${product.barcode}',
        jsonEncode({
          'cached_at': now.millisecondsSinceEpoch,
          'product': product.toJson(),
        }),
      );
    } catch (_) {
      // Cache lokal bersifat best-effort; kegagalan penyimpanan tidak menghambat form.
    }
  }
}
