import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../modules/module_registry.dart';
import '../theme/app_theme.dart';
import '../widgets/pn/pn_widgets.dart';
import '../widgets/pn/print_border.dart';

/// Nama ilustrasi garis per nomor modul (assets/illustrations).
const moduleIllustrations = {
  1: 'death_clock',
  2: 'recipe_alchemist',
  3: 'dead_drop',
  4: 'graveyard',
  5: 'preservation_grimoire',
};

/// Beranda: sapaan dan kartu kelima modul (padanan halaman depan situs).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final user = context.watch<ApiClient>().user;
    final name = user?.username ?? 'Tamu';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
      children: [
        PnHighlightedText(
          user == null ? 'Selamat datang, Tamu' : 'Halo, ${user.username}',
          highlight: name,
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          'Selamatkan sisa bahan sebelum terbuang.',
          style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 18),
        for (final module in appModules) ...[
          _FeatureCard(module: module, palette: palette),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

/// Kartu fitur: panel halftone + ilustrasi, nomor, judul, deskripsi, tautan.
class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.module, required this.palette});

  final ModuleInfo module;
  final PnPalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tone = palette.tone(module.tone);
    final shape = PrintBorder(
      side: BorderSide(color: palette.line, width: 1.5),
      radius: 8,
      shadowOffset: 4,
      shadowColor: palette.shadow,
      accent: tone,
    );
    return Card(
      key: Key('home-module-${module.number}'),
      margin: EdgeInsets.zero,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: () => module.open(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PnHalftone(illustration: moduleIllustrations[module.number] ?? 'death_clock', color: tone),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(module.number.toString().padLeft(2, '0'),
                        style: theme.textTheme.headlineSmall?.copyWith(color: tone)),
                    const SizedBox(height: 4),
                    Text(module.title, style: theme.textTheme.titleLarge?.copyWith(fontSize: 19)),
                    const SizedBox(height: 6),
                    Text(module.description, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 10),
                    PnBadge(label: 'Buka fitur', color: tone, icon: Icons.arrow_forward),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
