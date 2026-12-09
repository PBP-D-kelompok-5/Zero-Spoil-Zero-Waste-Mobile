import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';

enum DeadDropSnackTone { success, info, error }

const _indonesianMonths = <String>[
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

String formatDeadDropDateTime(DateTime dateTime) {
  final local = dateTime.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = _indonesianMonths[local.month - 1];
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$day $month ${local.year}, $hour:$minute';
}

Color deadDropStatusColor(PnPalette palette, String status) => switch (status) {
  'available' => palette.ecto,
  'reserved' => palette.ember,
  'claimed' => palette.hex,
  _ => palette.frost,
};

String deadDropStatusLabel(String status, [String? fallback]) =>
    switch (status) {
      'available' => 'Tersedia',
      'reserved' => 'Reserved',
      'claimed' => 'Claimed',
      _ => fallback ?? status,
    };

String deadDropStatusEyebrow(String status) => switch (status) {
  'available' => 'BAHAN MAKANAN',
  'reserved' => 'MENUNGGU PENJEMPUTAN',
  'claimed' => 'BERHASIL DIBAGIKAN',
  _ => 'THE DEAD DROP',
};

/// Stamp-style status badge matching Death Clock's StatusBadge and web .pn-badge.
class DeadDropStatusBadge extends StatelessWidget {
  const DeadDropStatusBadge({
    super.key,
    required this.status,
    this.fallbackLabel,
  });

  final String status;
  final String? fallbackLabel;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final color = deadDropStatusColor(palette, status);
    final label = deadDropStatusLabel(status, fallbackLabel);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

void showDeadDropSnackBar(
  BuildContext context,
  String message, {
  DeadDropSnackTone tone = DeadDropSnackTone.success,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  final theme = Theme.of(context);
  final palette = PnPalette.of(context);
  final color = switch (tone) {
    DeadDropSnackTone.success => palette.ecto,
    DeadDropSnackTone.info => palette.frost,
    DeadDropSnackTone.error => palette.blood,
  };
  final icon = switch (tone) {
    DeadDropSnackTone.success => Icons.check_circle_outline,
    DeadDropSnackTone.info => Icons.info_outline,
    DeadDropSnackTone.error => Icons.error_outline,
  };

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: theme.colorScheme.surface,
        elevation: 6,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(color: color, width: 1.5),
        ),
        content: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}
