import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../models/graveyard_analytics.dart';
import '../models/graveyard_item.dart';

/// Kartu ringkasan analitik dampak limbah makanan pada halaman The Graveyard.
///
/// Menggunakan metrik menyeluruh dari `GET /api/graveyard/analytics/` bila tersedia,
/// serta fallback perhitungan lokal dari [items] bila data server belum termuat.
class GraveyardSummaryCard extends StatelessWidget {
  const GraveyardSummaryCard({
    super.key,
    required this.items,
    this.analytics,
    this.isWide = false,
  });

  final List<GraveyardItem> items;
  final GraveyardAnalytics? analytics;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final server = analytics;

    final tiles = server != null
        ? _buildServerTiles(server, palette)
        : _buildFallbackTiles(palette);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < tiles.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: tiles[i]),
              ],
            ],
          )
        else ...[
          Row(
            children: [
              Expanded(child: tiles[0]),
              const SizedBox(width: 10),
              Expanded(child: tiles[1]),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: tiles[2]),
              const SizedBox(width: 10),
              Expanded(child: tiles[3]),
            ],
          ),
        ],
        if (server != null && server.categoryBreakdown.isNotEmpty) ...[
          const SizedBox(height: 12),
          _CategoryBreakdownCard(breakdown: server.categoryBreakdown),
        ],
      ],
    );
  }

  List<_MetricTile> _buildServerTiles(
    GraveyardAnalytics server,
    PnPalette palette,
  ) {
    final monthTitle = server.monthName.trim().isEmpty
        ? 'BULAN INI'
        : 'BULAN INI (${server.monthName.toUpperCase()})';
    final topCat = server.topCategory;

    return [
      _MetricTile(
        label: monthTitle,
        value: '${server.totalThisMonth} item',
        subtitle: 'Kerugian: ${formatRupiah(server.lossThisMonth)}',
        accent: palette.blood,
      ),
      _MetricTile(
        label: 'PALING SERING TERBUANG',
        value: topCat?.label ?? '—',
        subtitle: topCat != null
            ? 'Terbuang ${topCat.count} kali'
            : 'Belum ada catatan',
        accent: palette.ember,
      ),
      _MetricTile(
        label: 'TOTAL KERUGIAN UANG',
        value: formatRupiah(server.totalLoss),
        subtitle: 'Dari total ${server.totalItems} bahan',
        accent: palette.blood,
      ),
      _MetricTile(
        label: 'JEJAK KARBON (CO₂e)',
        value: '${server.totalCarbonKg.toStringAsFixed(2)} kg',
        subtitle: 'Bobot: ~${server.totalWeightKg.toStringAsFixed(2)} kg',
        accent: palette.frost,
      ),
    ];
  }

  List<_MetricTile> _buildFallbackTiles(PnPalette palette) {
    final totalLoss =
        items.fold<double>(0, (sum, item) => sum + item.estimatedLoss);
    final totalCarbon =
        items.fold<double>(0, (sum, item) => sum + item.estimatedCarbonKg);
    final totalWeight =
        items.fold<double>(0, (sum, item) => sum + item.effectiveWeightKg);

    return [
      _MetricTile(
        label: 'CATATAN NISAN',
        value: '${items.length} bahan',
        accent: palette.blood,
      ),
      _MetricTile(
        label: 'TOTAL KERUGIAN',
        value: formatRupiah(totalLoss),
        accent: palette.blood,
      ),
      _MetricTile(
        label: 'JEJAK KARBON',
        value: '${totalCarbon.toStringAsFixed(2)} kg CO₂e',
        accent: palette.frost,
      ),
      _MetricTile(
        label: 'BOBOT LIMBAH',
        value: '${totalWeight.toStringAsFixed(2)} kg',
        accent: palette.ember,
      ),
    ];
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.accent,
    this.subtitle,
  });

  final String label;
  final String value;
  final Color accent;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: accent.withValues(alpha: 0.6), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.muted,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.mono(context).copyWith(
              color: accent,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.muted,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryBreakdownCard extends StatelessWidget {
  const _CategoryBreakdownCard({required this.breakdown});

  final List<CategoryBreakdownItem> breakdown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final maxCount = breakdown.fold<int>(
      1,
      (maxVal, row) => row.count > maxVal ? row.count : maxVal,
    );

    return Container(
      key: const Key('graveyard-category-breakdown'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'DISTRIBUSI KATEGORI TERBUANG',
            style: theme.textTheme.labelSmall?.copyWith(
              color: palette.muted,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < breakdown.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    breakdown[i].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 4,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: breakdown[i].count / maxCount,
                      minHeight: 6,
                      color: palette.ember,
                      backgroundColor: palette.raised,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${breakdown[i].count}x',
                  style: AppTheme.mono(context).copyWith(
                    color: palette.ember,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
