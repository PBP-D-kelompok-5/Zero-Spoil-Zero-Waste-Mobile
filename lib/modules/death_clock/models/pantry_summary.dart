import 'pantry_item.dart';

/// Jumlah bahan per status dari `GET /api/death-clock/summary/`, untuk angka di chip filter.
class PantrySummary {
  const PantrySummary({required this.counts, required this.criticalDays});

  factory PantrySummary.fromJson(Map<String, dynamic> json) => PantrySummary(
        counts: (json['counts'] as Map<String, dynamic>)
            .map((key, value) => MapEntry(key, value as int)),
        criticalDays: json['critical_days'] as int,
      );

  /// Kunci: FLATLINING, CRITICAL, STABLE, RESURRECTED, dan ACTIVE (tiga yang pertama).
  final Map<String, int> counts;

  /// Batas hari status Critical (3 di situs web).
  final int criticalDays;

  int count(PantryStatus status) => counts[status.code] ?? 0;

  /// Bahan yang belum diolah, yaitu isi daftar tanpa filter status.
  int get active => counts['ACTIVE'] ?? 0;
}
