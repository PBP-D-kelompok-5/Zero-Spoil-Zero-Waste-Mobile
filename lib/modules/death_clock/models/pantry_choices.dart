/// Satu pilihan dropdown: [code] dikirim ke API, [label] ditampilkan.
class PantryChoice {
  const PantryChoice(this.code, this.label);

  final String code;
  final String label;
}

/// Pilihan form bahan, sama dengan `TextChoices` di `death_clock/models.py`.
/// Server tetap memvalidasi; daftar ini hanya untuk dropdown di aplikasi.
class PantryChoices {
  PantryChoices._();

  static const categories = [
    PantryChoice('VEG', 'Sayur & Buah'),
    PantryChoice('MEAT', 'Daging & Protein'),
    PantryChoice('DAIRY', 'Produk Olahan Susu'),
    PantryChoice('GRAIN', 'Biji-bijian & Makanan Kering'),
    PantryChoice('OTHER', 'Lainnya'),
  ];

  static const storages = [
    PantryChoice('FRIDGE', 'Kulkas'),
    PantryChoice('FREEZER', 'Freezer'),
    PantryChoice('PANTRY', 'Rak dapur'),
  ];

  static const units = [
    PantryChoice('pcs', 'buah'),
    PantryChoice('butir', 'butir'),
    PantryChoice('pack', 'bungkus'),
    PantryChoice('ikat', 'ikat'),
    PantryChoice('g', 'gram'),
    PantryChoice('kg', 'kg'),
    PantryChoice('ml', 'ml'),
    PantryChoice('l', 'liter'),
  ];

  /// Bawaan model Django saat menambah bahan.
  static const defaultCategory = 'OTHER';
  static const defaultStorage = 'FRIDGE';
  static const defaultUnit = 'pcs';

  /// Batas jumlah, sama dengan validator `quantity` di Django.
  static const minQuantity = 1;
  static const maxQuantity = 9999;

  static String labelOf(List<PantryChoice> choices, String code) => choices
      .firstWhere(
        (choice) => choice.code == code,
        orElse: () => PantryChoice(code, code),
      )
      .label;
}
