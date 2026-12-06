// Format tanggal modul Death Clock (tanpa package intl).

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Tanggal tanpa jam, misalnya untuk "hari ini".
DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// Format yang diterima API Django: `2026-11-24`.
String apiDate(DateTime value) {
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
}

/// Format tampilan: `24 Nov 2026`.
String displayDate(DateTime value) =>
    '${value.day} ${_months[value.month - 1]} ${value.year}';

/// Format tampilan dengan jam (waktu lokal HP): `24 Nov 2026, 19.05`.
String displayDateTime(DateTime value) {
  final local = value.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${displayDate(local)}, $hour.$minute';
}
