import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/pn/pn_widgets.dart';
import '../../../widgets/pn/print_border.dart';
import '../models/guide.dart';

/// Kartu panduan, padanan `partials/guide_list.html` situs: garis biru di
/// atas, label kategori + metode, judul, cuplikan isi, lalu penulis dan
/// jumlah upvote.
class GrimoireGuideCard extends StatelessWidget {
  final Guide guide;
  final VoidCallback onTap;

  const GrimoireGuideCard({
    super.key,
    required this.guide,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final theme = Theme.of(context);
    final shape = PrintBorder(
      side: BorderSide(color: palette.line, width: 1.5),
      radius: 8,
      shadowOffset: 5,
      shadowColor: palette.shadow,
      accent: palette.frost,
    );
    final small = theme.textTheme.bodySmall?.copyWith(fontSize: 12.5, color: palette.muted);

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Card(
        margin: EdgeInsets.zero,
        shape: shape,
        child: InkWell(
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (guide.categoryLabel.isNotEmpty) PnBadge(label: guide.categoryLabel, color: palette.frost),
                    if (guide.preservationMethod.isNotEmpty)
                      PnBadge(label: guide.preservationMethod, color: palette.muted),
                  ],
                ),
                const SizedBox(height: 14),
                Text(guide.title, style: theme.textTheme.titleLarge?.copyWith(fontSize: 19, height: 1.15)),
                if (guide.content.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    guide.content.trim(),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 14, height: 1.5),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: Text('oleh ${guide.author}', style: small)),
                    Text(
                      '👍 ${guide.totalUpvotes}',
                      key: Key('grimoire-upvotes-${guide.id}'),
                      style: small?.copyWith(color: palette.ember, fontWeight: FontWeight.w700),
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
