import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/pn/pn_widgets.dart';
import '../models/graveyard_item.dart';

/// Kartu satu catatan limbah pangan ("batu nisan") pada daftar The Graveyard.
class GraveyardItemCard extends StatelessWidget {
  const GraveyardItemCard({
    super.key,
    required this.item,
    required this.onTap,
    this.onEdit,
    this.onDelete,
  });

  final GraveyardItem item;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final mono = AppTheme.mono(context);

    return Card(
      key: Key('graveyard-item-${item.id}'),
      margin: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: onTap,
        customBorder: theme.cardTheme.shape,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const PnTombstone(width: 26, height: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.name,
                      style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, height: 1.25),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PnBadge(label: item.categoryLabel, color: palette.blood, uppercase: false),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.info_outline, size: 15, color: palette.ember),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.reasonLabel.isEmpty ? item.reason : item.reasonLabel,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              if (item.notes.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  '"${item.notes.trim()}"',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.muted,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Divider(
                height: 1,
                color: palette.line.withValues(alpha: 0.35),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                      '${item.quantity} ${item.unitLabel} · ${formatGraveyardDate(item.disposedAt)}',
                      style: mono.copyWith(color: palette.muted),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          formatRupiah(item.estimatedLoss),
                          style: mono.copyWith(
                            color: palette.blood,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${item.estimatedCarbonKg.toStringAsFixed(2)} kg CO₂e',
                          style: mono.copyWith(color: palette.frost),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (onEdit != null || onDelete != null) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    if (onEdit != null)
                      TextButton.icon(
                        key: Key('graveyard-item-edit-${item.id}'),
                        style: TextButton.styleFrom(
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 15),
                        label: const Text('Edit'),
                      ),
                    if (onEdit != null && onDelete != null)
                      const SizedBox(width: 4),
                    if (onDelete != null)
                      TextButton.icon(
                        key: Key('graveyard-item-delete-${item.id}'),
                        style: TextButton.styleFrom(
                          foregroundColor: palette.blood,
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline, size: 15),
                        label: const Text('Hapus'),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
