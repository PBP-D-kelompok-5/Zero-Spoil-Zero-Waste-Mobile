import 'dates.dart';
import 'pantry_choices.dart';
import 'pantry_item.dart';

/// Isi form tambah/ubah bahan. Dikirim sebagai body `POST items/` atau `PUT items/<id>/`.
class PantryItemDraft {
  PantryItemDraft({
    this.name = '',
    this.category = PantryChoices.defaultCategory,
    this.quantity = 1,
    this.unit = PantryChoices.defaultUnit,
    this.storage = PantryChoices.defaultStorage,
    DateTime? purchaseDate,
    this.expiryDate,
    this.notes = '',
  }) : purchaseDate = purchaseDate ?? dateOnly(DateTime.now());

  /// Isi awal form ubah. Tanggal kedaluwarsa hasil perkiraan dibiarkan kosong,
  /// supaya server menghitung ulang bila kategori atau tempat simpan diganti.
  factory PantryItemDraft.fromItem(PantryItem item) => PantryItemDraft(
        name: item.name,
        category: item.category,
        quantity: item.quantity,
        unit: item.unit,
        storage: item.storage,
        purchaseDate: item.purchaseDate,
        expiryDate: item.expiryIsEstimate ? null : item.expiryDate,
        notes: item.notes,
      );

  String name;
  String category;
  int quantity;
  String unit;
  String storage;
  DateTime purchaseDate;

  /// null = server memperkirakan dari kategori dan tempat simpan.
  DateTime? expiryDate;
  String notes;

  bool get autoExpiry => expiryDate == null;

  Map<String, dynamic> toJson() {
    final expiry = expiryDate;
    return {
      'name': name.trim(),
      'category': category,
      'quantity': quantity,
      'unit': unit,
      'storage': storage,
      'purchase_date': apiDate(purchaseDate),
      'expiry_date': expiry == null ? null : apiDate(expiry),
      'notes': notes.trim(),
    };
  }
}
