import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/pn/pn_widgets.dart';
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
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tiles[0]),
                const SizedBox(width: 12),
                Expanded(child: tiles[1]),
              ],
            ),
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tiles[2]),
                const SizedBox(width: 12),
                Expanded(child: tiles[3]),
              ],
            ),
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
            : 'Belum ada catatan limbah',
        accent: palette.ember,
      ),
      _MetricTile(
        label: 'TOTAL KERUGIAN UANG',
        value: formatRupiah(server.totalLoss),
        subtitle: 'Dari total ${server.totalItems} bahan terbuang',
        accent: palette.blood,
        valueColor: palette.blood,
      ),
      _MetricTile(
        label: 'JEJAK KARBON (CO₂e)',
        value: '${server.totalCarbonKg.toStringAsFixed(2)} kg',
        subtitle: 'Bobot sampah bersih: ~${server.totalWeightKg.toStringAsFixed(2)} kg',
        accent: palette.frost,
        valueColor: palette.frost,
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
        valueColor: palette.blood,
      ),
      _MetricTile(
        label: 'JEJAK KARBON',
        value: '${totalCarbon.toStringAsFixed(2)} kg CO₂e',
        accent: palette.frost,
        valueColor: palette.frost,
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
    this.valueColor,
  });

  final String label;
  final String value;
  final Color accent;
  final String? subtitle;

  /// Warna angka; bawaan tinta biasa (seperti `dc-tile` situs).
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.line, width: 1.5),
        boxShadow: [BoxShadow(color: palette.shadow, offset: const Offset(4, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  style: AppTheme.mono(context).copyWith(
                    color: accent,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.displaySmall?.copyWith(
              color: valueColor ?? palette.ink,
              fontSize: 28,
              height: 1.0,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(color: palette.muted, fontSize: 12.5),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.line, width: 1.5),
        boxShadow: [BoxShadow(color: palette.shadow, offset: const Offset(4, 4))],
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
                  child: PnMeter(
                    value: breakdown[i].count / maxCount,
                    color: palette.ember,
                    height: 12,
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
