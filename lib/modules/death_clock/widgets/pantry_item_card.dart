import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/pn/pn_widgets.dart';
import '../../../widgets/pn/print_border.dart';
import '../models/dates.dart';
import '../models/pantry_item.dart';
import 'quantity_stepper.dart';
import 'status_badge.dart';

/// Kartu satu bahan, padanan `templates/death_clock/partials/item_card.html`:
/// nama, kategori · tempat simpan, cap status, hitung mundur, meter sisa umur,
/// lalu aksi langsung (jumlah, sudah diolah, ubah, ke Graveyard, hapus).
/// Ketuk kartu untuk membuka detail ([onTap]).
class PantryItemCard extends StatelessWidget {
  const PantryItemCard({
    super.key,
    required this.item,
    this.onTap,
    this.busy = false,
    this.onQuantity,
    this.onResurrect,
    this.onEdit,
    this.onBury,
    this.onDelete,
  });

  final PantryItem item;
  final VoidCallback? onTap;
  final bool busy;
  final ValueChanged<int>? onQuantity;
  final VoidCallback? onResurrect;
  final VoidCallback? onEdit;
  final VoidCallback? onBury;
  final VoidCallback? onDelete;

  bool get _hasActions =>
      onQuantity != null || onResurrect != null || onEdit != null || onBury != null || onDelete != null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final color = palette.tone(item.status.tone);
    final shape = PrintBorder(
      side: BorderSide(color: palette.line, width: 1.5),
      radius: 8,
      shadowOffset: 5,
      shadowColor: palette.shadow,
      accent: color,
    );

    return Card(
      margin: EdgeInsets.zero,
      shape: shape,
      child: InkWell(
        onTap: onTap,
        customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: theme.textTheme.titleMedium?.copyWith(fontSize: 18),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${item.categoryLabel} · ${item.storageLabel}',
                          style: theme.textTheme.bodySmall?.copyWith(color: palette.muted, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Tooltip(
                    message: item.status.hint,
                    child: StatusBadge(label: item.statusLabel, color: color),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      item.isResurrected ? 'Diselamatkan' : item.countdownLabel,
                      style: theme.textTheme.headlineSmall?.copyWith(color: color, fontSize: 24),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    item.isResurrected
                        ? (item.resurrectedAt == null ? '' : displayDate(item.resurrectedAt!.toLocal()))
                        : '${item.expiryIsEstimate ? '≈ ' : ''}${displayDate(item.expiryDate)}',
                    style: theme.textTheme.bodySmall?.copyWith(color: palette.muted, fontSize: 14),
                  ),
                ],
              ),
              if (!item.isResurrected) ...[
                const SizedBox(height: 12),
                PnMeter(value: item.lifePercent / 100, color: color, semanticsLabel: 'Sisa umur ${item.name}'),
              ],
              if (item.notes.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(item.notes, style: theme.textTheme.bodySmall?.copyWith(fontSize: 14)),
              ],
              if (_hasActions) ...[
                const SizedBox(height: 16),
                Divider(height: 1, color: palette.line.withValues(alpha: 0.6)),
                const SizedBox(height: 14),
                _Actions(card: this, color: color),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.card, required this.color});

  final PantryItemCard card;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final item = card.item;
    final palette = PnPalette.of(context);
    final theme = Theme.of(context);
    final busy = card.busy;
    const small = Size(0, 36);
    final linkStyle = TextButton.styleFrom(
      minimumSize: small,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      textStyle: theme.textTheme.labelLarge?.copyWith(fontSize: 13),
    );
    final dangerStyle = linkStyle.copyWith(foregroundColor: WidgetStatePropertyAll(palette.blood));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            if (item.isResurrected)
              Text(item.quantityLabel, style: theme.textTheme.bodySmall?.copyWith(color: palette.muted))
            else
              QuantityStepper(
                keyPrefix: 'dc-card-qty-${item.id}',
                compact: true,
                quantity: item.quantity,
                unitLabel: item.unitLabel,
                onChanged: busy ? null : card.onQuantity,
              ),
            if (card.onResurrect != null)
              item.isResurrected
                  ? OutlinedButton(
                      key: Key('dc-card-revive-${item.id}'),
                      style: OutlinedButton.styleFrom(minimumSize: small, padding: const EdgeInsets.symmetric(horizontal: 12)),
                      onPressed: busy ? null : card.onResurrect,
                      child: const Text('Kembalikan'),
                    )
                  : FilledButton(
                      key: Key('dc-card-resurrect-${item.id}'),
                      style: FilledButton.styleFrom(
                        minimumSize: small,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        backgroundColor: Color.alphaBlend(palette.hex.withValues(alpha: 0.2), palette.card),
                        foregroundColor: palette.hex,
                      ),
                      onPressed: busy ? null : card.onResurrect,
                      child: const Text('✓ Sudah diolah'),
                    ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 2,
          children: [
            if (!item.isResurrected && card.onEdit != null)
              TextButton(
                key: Key('dc-card-edit-${item.id}'),
                style: linkStyle.copyWith(foregroundColor: WidgetStatePropertyAll(palette.ink)),
                onPressed: busy ? null : card.onEdit,
                child: const Text('Ubah'),
              ),
            if (!item.isResurrected && card.onBury != null)
              Tooltip(
                message: 'Bahan busuk/kedaluwarsa? Pindahkan ke Graveyard',
                child: TextButton(
                  key: Key('dc-card-bury-${item.id}'),
                  style: dangerStyle,
                  onPressed: busy ? null : card.onBury,
                  child: const Text('Ke Graveyard'),
                ),
              ),
            if (card.onDelete != null)
              TextButton(
                key: Key('dc-card-delete-${item.id}'),
                style: dangerStyle,
                onPressed: busy ? null : card.onDelete,
                child: const Text('Hapus'),
              ),
          ],
        ),
      ],
    );
  }
}
