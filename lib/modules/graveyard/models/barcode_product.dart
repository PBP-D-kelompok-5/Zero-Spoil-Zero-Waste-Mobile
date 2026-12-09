import 'graveyard_choices.dart';

/// Status hasil pemindaian & pencarian barcode kemasan di OpenFoodFacts.
enum BarcodeLookupStatus {
  found,
  notFound,
  networkError,
  invalidBarcode,
}

/// Data produk hasil ekstraksi dari OpenFoodFacts API v2 atau cache lokal.
class BarcodeProduct {
  const BarcodeProduct({
    required this.barcode,
    required this.name,
    required this.category,
    required this.weightG,
    required this.unit,
    this.quantityLabel,
    this.fromCache = false,
  });

  factory BarcodeProduct.fromJson(
    Map<String, dynamic> json, {
    bool fromCache = false,
  }) {
    final barcode = (json['barcode'] as String? ?? '').trim();
    final name = (json['name'] as String? ?? '').trim();
    final rawCategory = (json['category'] as String? ?? 'OTHER').trim();
    final validCategory =
        GraveyardChoices.categories.any((c) => c.code == rawCategory)
            ? rawCategory
            : 'OTHER';
    final rawUnit = (json['unit'] as String? ?? 'pack').trim();
    final validUnit = GraveyardChoices.units.any((u) => u.code == rawUnit)
        ? rawUnit
        : 'pack';
    final rawWeight = (json['weight_g'] as num?)?.toDouble() ?? 0.0;
    final clampedWeight =
        rawWeight.clamp(0.0, GraveyardChoices.maxWeightG).toDouble();

    return BarcodeProduct(
      barcode: barcode,
      name: name.length > 120 ? name.substring(0, 120) : name,
      category: validCategory,
      weightG: clampedWeight,
      unit: validUnit,
      quantityLabel: (json['quantity_label'] as String?)?.trim(),
      fromCache: fromCache,
    );
  }

  final String barcode;
  final String name;
  final String category;
  final double weightG;
  final String unit;
  final String? quantityLabel;
  final bool fromCache;

  Map<String, dynamic> toJson() => {
        'barcode': barcode,
        'name': name,
        'category': category,
        'weight_g': weightG,
        'unit': unit,
        if (quantityLabel != null && quantityLabel!.isNotEmpty)
          'quantity_label': quantityLabel,
      };

  BarcodeProduct copyWith({bool? fromCache}) => BarcodeProduct(
        barcode: barcode,
        name: name,
        category: category,
        weightG: weightG,
        unit: unit,
        quantityLabel: quantityLabel,
        fromCache: fromCache ?? this.fromCache,
      );
}

/// Hasil pembungkus [BarcodeProduct] beserta status dan pesan untuk UI.
class BarcodeLookupResult {
  const BarcodeLookupResult({
    required this.status,
    required this.barcode,
    this.product,
    this.message,
  });

  final BarcodeLookupStatus status;
  final String barcode;
  final BarcodeProduct? product;
  final String? message;

  bool get isFound => status == BarcodeLookupStatus.found && product != null;
}

/// Menyusun nama produk yang rapi dengan menggabungkan merek utama (jika belum
/// terkandung di nama produk) lalu membatasi panjangnya maksimal 120 karakter.
String buildProductName({
  String? productNameId,
  String? productName,
  String? brands,
}) {
  final preferred = [
    productNameId?.trim() ?? '',
    productName?.trim() ?? '',
  ].firstWhere((s) => s.isNotEmpty, orElse: () => '');

  final primaryBrand = (brands ?? '')
      .split(',')
      .map((part) => part.trim())
      .firstWhere((part) => part.isNotEmpty, orElse: () => '');

  var combined = preferred;
  if (combined.isEmpty) {
    combined = primaryBrand;
  } else if (primaryBrand.isNotEmpty &&
      !combined.toLowerCase().contains(primaryBrand.toLowerCase())) {
    combined = '$primaryBrand $combined';
  }

  combined = combined.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (combined.length > 120) {
    combined = combined.substring(0, 120).trim();
  }
  return combined;
}

/// Mengonversi kuantitas kemasan OpenFoodFacts menjadi berat bersih (gram) dan
/// satuan [GraveyardChoices.units] yang sesuai.
({double weightG, String unit}) parseWeightAndUnit({
  dynamic productQuantity,
  String? productQuantityUnit,
  String? rawQuantity,
}) {
  double? amount;
  var sourceUnit = (productQuantityUnit ?? '').trim().toLowerCase();

  final numericQty = switch (productQuantity) {
    final num n => n.toDouble(),
    final String s => double.tryParse(s.trim().replaceAll(',', '.')),
    _ => null,
  };
  if (numericQty != null && numericQty > 0) {
    amount = numericQty;
  }

  final rawText = (rawQuantity ?? '').trim();
  if (amount == null && rawText.isNotEmpty) {
    final multipackMatch = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*[x×]\s*(\d+(?:[.,]\d+)?)\s*(kg|g|gr|gram|ml|l|liter)\b',
      caseSensitive: false,
    ).firstMatch(rawText);
    if (multipackMatch != null) {
      final count =
          double.tryParse(multipackMatch.group(1)!.replaceAll(',', '.')) ?? 1;
      final each =
          double.tryParse(multipackMatch.group(2)!.replaceAll(',', '.')) ?? 0;
      if (count > 0 && each > 0) {
        amount = count * each;
        sourceUnit = multipackMatch.group(3)!.toLowerCase();
      }
    } else {
      final singleMatch = RegExp(
        r'(\d+(?:[.,]\d+)?)\s*(kg|g|gr|gram|ml|l|liter)\b',
        caseSensitive: false,
      ).firstMatch(rawText);
      if (singleMatch != null) {
        final parsed =
            double.tryParse(singleMatch.group(1)!.replaceAll(',', '.'));
        if (parsed != null && parsed > 0) {
          amount = parsed;
          sourceUnit = singleMatch.group(2)!.toLowerCase();
        }
      }
    }
  }

  if (amount == null || amount <= 0) {
    return (weightG: 0.0, unit: 'pack');
  }

  final normalizedUnit = switch (sourceUnit) {
    'kg' || 'kilogram' => 'kg',
    'l' || 'liter' || 'litre' => 'l',
    'ml' || 'milliliter' => 'ml',
    _ => 'g',
  };

  final double gramsRaw = switch (normalizedUnit) {
    'kg' || 'l' => amount * 1000.0,
    _ => amount,
  };
  final weightG =
      double.parse(gramsRaw.clamp(0.0, GraveyardChoices.maxWeightG).toStringAsFixed(2));

  // Pilih satuan 'l' atau 'kg' jika kelipatan bulat 1000g, selain itu 'pack'
  // agar quantity=1 merepresentasikan 1 kemasan utuh dengan weight_g tepat.
  final String mappedUnit;
  if (normalizedUnit == 'l' && gramsRaw >= 1000 && gramsRaw % 1000 == 0) {
    mappedUnit = 'l';
  } else if (normalizedUnit == 'kg' && gramsRaw >= 1000 && gramsRaw % 1000 == 0) {
    mappedUnit = 'kg';
  } else {
    mappedUnit = 'pack';
  }

  return (weightG: weightG, unit: mappedUnit);
}

/// Memetakan tag kategori OpenFoodFacts ke 5 kode kategori Modul 4.
String mapOpenFoodFactsCategory(Iterable<dynamic> categoriesTags) {
  final joined = categoriesTags
      .map((tag) => tag.toString().toLowerCase())
      .join(' ');
  if (joined.isEmpty) return 'OTHER';

  bool hasAny(List<String> keywords) =>
      keywords.any((keyword) => joined.contains(keyword));

  if (hasAny([
    'dairy',
    'milk',
    'cheese',
    'yogurt',
    'yoghurt',
    'butter',
    'cream',
    'susu',
    'keju',
    'mentega',
  ])) {
    return 'DAIRY';
  }
  if (hasAny([
    'meat',
    'poultry',
    'fish',
    'seafood',
    'egg',
    'tofu',
    'tempeh',
    'tempe',
    'chicken',
    'beef',
    'sausage',
    'daging',
    'ikan',
    'telur',
    'ayam',
    'sapi',
    'tahu',
  ])) {
    return 'MEAT';
  }
  if (hasAny([
    'vegetable',
    'fruit',
    'salad',
    'produce',
    'sayur',
    'buah',
  ])) {
    return 'VEG';
  }
  if (hasAny([
    'bread',
    'cereal',
    'pasta',
    'noodle',
    'rice',
    'flour',
    'biscuit',
    'snack',
    'cracker',
    'grain',
    'bakery',
    'roti',
    'mie',
    'mi',
    'beras',
    'biskuit',
    'tepung',
    'kue',
  ])) {
    return 'GRAIN';
  }
  return 'OTHER';
}
