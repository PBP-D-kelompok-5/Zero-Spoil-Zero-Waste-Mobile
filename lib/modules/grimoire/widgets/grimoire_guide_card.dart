import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/pn/pn_widgets.dart';
import '../../../widgets/pn/print_border.dart';
import '../models/guide.dart';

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

    final shape = PrintBorder(
      side: BorderSide(color: palette.line, width: 1.5),
      radius: 8,
      shadowOffset: 4,
      shadowColor: palette.shadow,
      accent: palette.frost,
    );
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: shape,
      child: ListTile(
        shape: shape,
        contentPadding: const EdgeInsets.fromLTRB(14, 14, 10, 8),
        leading: PnHalftone(
          illustration: 'preservation_grimoire',
          color: palette.frost,
          size: 46,
          icon: Icons.menu_book_outlined,
        ),
        title: Text(
          guide.title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
        ),
        subtitle: Text(
          style: AppTheme.mono(context).copyWith(fontSize: 11, color: palette.muted),
          [
            if (guide.categoryLabel.isNotEmpty) guide.categoryLabel,
            if (guide.preservationMethod.isNotEmpty) guide.preservationMethod,
            '▲ ${guide.totalUpvotes}',
          ].join(' • '),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}