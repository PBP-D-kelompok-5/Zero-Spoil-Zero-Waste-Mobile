/// Pilihan nilai (enum) dan konstanta validasi untuk modul The Graveyard,
/// diselaraskan dengan `graveyard/models.py` dan `graveyard/forms.py` di Django.
class GraveyardChoice {
  const GraveyardChoice(this.code, this.label);

  final String code;
  final String label;
}

class GraveyardChoices {
  GraveyardChoices._();

  static const int minQuantity = 1;
  static const int maxQuantity = 9999;
  static const double maxEstimatedLoss = 9999999999.99;
  static const double maxWeightG = 99999999.99;

  static const List<GraveyardChoice> categories = [
    GraveyardChoice('VEG', 'Sayur & Buah'),
    GraveyardChoice('MEAT', 'Daging & Protein'),
    GraveyardChoice('DAIRY', 'Produk Olahan Susu'),
    GraveyardChoice('GRAIN', 'Biji-bijian & Makanan Kering'),
    GraveyardChoice('OTHER', 'Lainnya'),
  ];

  static const List<GraveyardChoice> reasons = [
    GraveyardChoice('EXPIRED', 'Sudah melewati tanggal kedaluwarsa'),
    GraveyardChoice('FORGOTTEN', 'Terlupa di sudut kulkas / rak'),
    GraveyardChoice('SPOILED_EARLY', 'Membusuk sebelum tanggal kedaluwarsa'),
    GraveyardChoice(
      'SMELL_TEXTURE',
      'Gagal uji sensori (bau tidak sedap / tekstur rusak)',
    ),
    GraveyardChoice('MOLD', 'Berjamur / terkontaminasi'),
    GraveyardChoice('OVERCOOKED', 'Porsi masak berlebih / sisa makanan tidak habis'),
    GraveyardChoice('OTHER', 'Alasan lainnya'),
  ];

  static const List<GraveyardChoice> units = [
    GraveyardChoice('pcs', 'buah'),
    GraveyardChoice('butir', 'butir'),
    GraveyardChoice('pack', 'bungkus'),
    GraveyardChoice('ikat', 'ikat'),
    GraveyardChoice('g', 'gram'),
    GraveyardChoice('kg', 'kg'),
    GraveyardChoice('ml', 'ml'),
    GraveyardChoice('l', 'liter'),
  ];

  static String labelFor(List<GraveyardChoice> choices, String code) {
    for (final choice in choices) {
      if (choice.code == code) return choice.label;
    }
    return code;
  }
}

DateTime graveyardDateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String formatIsoDate(DateTime d) {
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$m-$day';
}

DateTime? parseIsoDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final parsed = DateTime.tryParse(raw.trim());
  if (parsed == null) return null;
  return graveyardDateOnly(parsed);
}
