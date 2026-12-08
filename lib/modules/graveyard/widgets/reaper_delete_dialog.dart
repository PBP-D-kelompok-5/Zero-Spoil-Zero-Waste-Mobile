import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/pn/print_border.dart';

/// Dialog konfirmasi penghapusan catatan nisan bertema *Grim Reaper*,
/// padanan modal konfirmasi di `templates/graveyard/graveyard_list.html`.
Future<bool> showReaperDeleteDialog(
  BuildContext context, {
  required String itemName,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      final palette = PnPalette.of(dialogContext);

      return AlertDialog(
        shape: PrintBorder(
          side: BorderSide(color: palette.line, width: 1.5),
          radius: 8,
          shadowOffset: 8,
          shadowColor: palette.shadow,
          accent: palette.blood,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: palette.blood.withValues(alpha: 0.14),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28), bottom: Radius.circular(4)),
                border: Border.all(
                  color: palette.blood.withValues(alpha: 0.55),
                  width: 1.5,
                ),
              ),
              child: Icon(
                Icons.dangerous_outlined,
                color: palette.blood,
                size: 30,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'RITUAL PEMUSNAHAN NISAN',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: palette.blood,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Panggil Sang Maut?',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            Text.rich(
              TextSpan(
                style: theme.textTheme.bodyMedium,
                children: [
                  const TextSpan(
                    text: 'Apakah kamu yakin ingin melenyapkan catatan ',
                  ),
                  TextSpan(
                    text: itemName,
                    style: TextStyle(
                      color: palette.blood,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const TextSpan(text: ' dari Graveyard?'),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: palette.raised.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: theme.colorScheme.outline.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                '"Arwah bahan pangan ini akan dijemput Sang Maut dan sirna selamanya dari catatan batu nisan."',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.muted,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            key: const Key('graveyard-delete-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batalkan'),
          ),
          FilledButton.icon(
            key: const Key('graveyard-delete-confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: palette.blood,
              foregroundColor: theme.colorScheme.onError,
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Lenyapkan'),
          ),
        ],
      );
    },
  );
  return result ?? false;
}
