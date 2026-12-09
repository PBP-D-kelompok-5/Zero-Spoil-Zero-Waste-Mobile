import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/pn/pn_widgets.dart';
import '../../../widgets/pn/print_border.dart';
import '../models/graveyard_item.dart';

/// Kartu satu catatan limbah pangan ("batu nisan"), padanan kartu memorial
/// versi HP di `templates/graveyard/partials/item_list.html`: garis merah di
/// atas, nama + kategori + jumlah, kerugian di kanan, kotak alasan, tanggal,
/// lalu emisi CO₂ dan tautan Edit · Hapus.
class GraveyardItemCard extends StatelessWidget {
  const GraveyardItemCard({
    super.key,
    required this.item,
    required this.onTap,
    this.onLongPress,
    this.onEdit,
    this.onDelete,
    this.selectionMode = false,
    this.selected = false,
  });

  final GraveyardItem item;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool selectionMode;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(fontSize: 12.5, color: palette.muted);
    final shape = PrintBorder(
      side: BorderSide(
        color: (selectionMode && selected) ? palette.blood : palette.line,
        width: (selectionMode && selected) ? 2.2 : 1.5,
      ),
      radius: 8,
      shadowOffset: 5,
      shadowColor: palette.shadow,
      accent: palette.blood,
    );
    final linkStyle = TextButton.styleFrom(
      minimumSize: Size.zero,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: theme.textTheme.bodySmall?.copyWith(fontSize: 13, fontWeight: FontWeight.w700),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        key: Key('graveyard-item-${item.id}'),
        margin: EdgeInsets.zero,
        color: (selectionMode && selected)
            ? Color.alphaBlend(
                palette.blood.withValues(alpha: 0.08),
                palette.card,
              )
            : null,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (selectionMode) ...[
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: Checkbox(
                            key: Key('graveyard-item-checkbox-${item.id}'),
                            value: selected,
                            activeColor: palette.blood,
                            onChanged: (_) => onTap(),
                          ),
                        ),
                      ),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleLarge?.copyWith(fontSize: 19, height: 1.15),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              PnBadge(label: item.categoryLabel, color: palette.blood, uppercase: false),
                              Text('${item.quantity} ${item.unitLabel}', style: small),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      formatRupiah(item.estimatedLoss),
                      style: theme.textTheme.titleSmall?.copyWith(color: palette.blood),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: palette.background,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: palette.line.withValues(alpha: 0.6)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.reasonLabel.isEmpty ? item.reason : item.reasonLabel,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 12.5,
                          color: palette.ember,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (item.notes.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          '"${item.notes.trim()}"',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: small?.copyWith(fontStyle: FontStyle.italic),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    Text.rich(
                      TextSpan(children: [
                        const TextSpan(text: 'Dibuang: '),
                        TextSpan(
                          text: formatGraveyardDate(item.disposedAt),
                          style: TextStyle(fontWeight: FontWeight.w700, color: palette.ink),
                        ),
                      ]),
                      style: small,
                    ),
                    if (item.expiryDate != null && item.expiryDate!.isNotEmpty)
                      Text('Expired: ${formatGraveyardDate(item.expiryDate)}', style: small),
                  ],
                ),
                const SizedBox(height: 10),
                Divider(height: 1, color: palette.line.withValues(alpha: 0.5)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message: 'Estimasi jejak emisi karbon limbah',
                        child: Text(
                          '~${item.estimatedCarbonKg.toStringAsFixed(2)} kg CO₂e',
                          style: small?.copyWith(color: palette.frost),
                        ),
                      ),
                    ),
                    if (!selectionMode && onEdit != null)
                      TextButton(
                        key: Key('graveyard-item-edit-${item.id}'),
                        style: linkStyle.copyWith(foregroundColor: WidgetStatePropertyAll(palette.ink)),
                        onPressed: onEdit,
                        child: const Text('Edit'),
                      ),
                    if (!selectionMode && onEdit != null && onDelete != null)
                      Text('·', style: small),
                    if (!selectionMode && onDelete != null)
                      TextButton(
                        key: Key('graveyard-item-delete-${item.id}'),
                        style: linkStyle.copyWith(foregroundColor: WidgetStatePropertyAll(palette.blood)),
                        onPressed: onDelete,
                        child: const Text('Hapus'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
