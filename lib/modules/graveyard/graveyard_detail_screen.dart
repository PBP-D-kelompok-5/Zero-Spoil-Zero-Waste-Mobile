import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pn/pn_page.dart';
import '../../widgets/pn/pn_widgets.dart';
import 'graveyard_form_screen.dart';
import 'graveyard_service.dart';
import 'models/graveyard_item.dart';
import 'widgets/reaper_delete_dialog.dart';

/// Halaman detail satu catatan bahan makanan yang berakhir di The Graveyard.
///
/// Mengambil data terbaru dari `GET /api/graveyard/items/<id>/` sambil tetap
/// menampilkan [initialItem] bila dikirim dari halaman daftar, serta mendukung
/// aksi Edit (`PUT`) dan Hapus (`DELETE`) dengan konfirmasi Sang Maut.
class GraveyardDetailScreen extends StatefulWidget {
  const GraveyardDetailScreen({
    super.key,
    required this.itemId,
    this.initialItem,
    this.onUpdated,
    this.onDeleted,
  });

  final int itemId;
  final GraveyardItem? initialItem;
  final ValueChanged<GraveyardItem>? onUpdated;
  final ValueChanged<int>? onDeleted;

  @override
  State<GraveyardDetailScreen> createState() => _GraveyardDetailScreenState();
}

class _GraveyardDetailScreenState extends State<GraveyardDetailScreen> {
  GraveyardItem? _item;
  bool _loading = false;
  bool _busy = false;
  String? _error;

  GraveyardService get _service =>
      GraveyardService(context.read<ApiClient>());

  @override
  void initState() {
    super.initState();
    _item = widget.initialItem;
    Future.microtask(_fetchDetail);
  }

  Future<void> _fetchDetail() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final fetched = await _service.fetchItem(widget.itemId);
      if (!mounted) return;
      setState(() {
        _item = fetched;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = graveyardErrorText(error);
        _loading = false;
      });
    }
  }

  Future<void> _edit() async {
    final current = _item;
    if (current == null || _busy) return;
    final updated = await Navigator.of(context).push<GraveyardItem>(
      MaterialPageRoute<GraveyardItem>(
        builder: (_) => GraveyardFormScreen(item: current),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() => _item = updated);
    widget.onUpdated?.call(updated);
  }

  Future<void> _delete() async {
    final current = _item;
    if (current == null || _busy) return;
    final confirmed = await showReaperDeleteDialog(
      context,
      itemName: current.name,
    );
    if (!confirmed || !mounted) return;

    final service = _service;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    try {
      await service.deleteItem(current.id);
      widget.onDeleted?.call(current.id);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Arwah "${current.name}" telah dilenyapkan dari Graveyard.',
            ),
          ),
        );
      navigator.pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(graveyardErrorText(error))),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final item = _item;

    return PnScaffold(
      activeModule: 4,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 0),
            child: Row(
              children: [
                Expanded(child: Text('DETAIL BATU NISAN', style: PnType.label(context, color: palette.blood, size: 12))),
                Tooltip(
                  message: 'Ubah catatan',
                  child: OutlinedButton(
                    key: const Key('graveyard-detail-edit'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                    onPressed: (_busy || item == null) ? null : _edit,
                    child: const Text('Ubah'),
                  ),
                ),
                Tooltip(
                  message: 'Hapus catatan',
                  child: TextButton(
                    key: const Key('graveyard-detail-delete'),
                    style: TextButton.styleFrom(foregroundColor: palette.blood),
                    onPressed: (_busy || item == null) ? null : _delete,
                    child: const Text('Hapus'),
                  ),
                ),
                IconButton(
                  onPressed: (_loading || _busy) ? null : _fetchDetail,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Muat ulang',
                ),
              ],
            ),
          ),
          Expanded(child: _buildBody(context, theme, palette, item)),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ThemeData theme,
    PnPalette palette,
    GraveyardItem? item,
  ) {
    if (_loading && item == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && item == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: palette.blood),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _fetchDetail,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (item == null) {
      return const Center(child: Text('Catatan tidak ditemukan.'));
    }

    final mono = AppTheme.mono(context);

    return RefreshIndicator(
      onRefresh: _fetchDetail,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_loading) ...[
            LinearProgressIndicator(color: palette.blood),
            const SizedBox(height: 12),
          ],
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: palette.blood.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: palette.blood),
              ),
              child: Text(
                _error!,
                style: theme.textTheme.bodySmall?.copyWith(color: palette.blood),
              ),
            ),
          ],
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: PnPalette.of(context).card,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: PnPalette.of(context).line, width: 1.5),
              boxShadow: [BoxShadow(color: PnPalette.of(context).shadow, offset: const Offset(4, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const PnTombstone(width: 56, height: 68),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PnBadge(label: item.categoryLabel, color: palette.blood, uppercase: false),
                          const SizedBox(height: 8),
                          Text(item.name, style: theme.textTheme.headlineMedium),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: palette.ember),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item.reasonLabel.isEmpty ? item.reason : item.reasonLabel,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _HighlightBox(
                  label: 'KERUGIAN UANG',
                  value: formatRupiah(item.estimatedLoss),
                  accent: palette.blood,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HighlightBox(
                  label: 'JEJAK KARBON',
                  value: '${item.estimatedCarbonKg.toStringAsFixed(2)} kg CO₂e',
                  accent: palette.frost,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: PnPalette.of(context).card,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: PnPalette.of(context).line, width: 1.5),
              boxShadow: [BoxShadow(color: PnPalette.of(context).shadow, offset: const Offset(4, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RINCIAN PENCATATAN',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.muted,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 12),
                _DetailRow(
                  label: 'Kuantitas',
                  value: '${item.quantity} ${item.unitLabel}',
                  valueStyle: mono,
                ),
                _DetailRow(
                  label: 'Berat Tercatat',
                  value: '${item.weightG.toStringAsFixed(0)} g',
                  valueStyle: mono,
                ),
                _DetailRow(
                  label: 'Berat Efektif',
                  value: '${item.effectiveWeightKg.toStringAsFixed(2)} kg',
                  valueStyle: mono,
                ),
                _DetailRow(
                  label: 'Tanggal Dibuang',
                  value: formatGraveyardDate(item.disposedAt),
                  valueStyle: mono,
                ),
                _DetailRow(
                  label: 'Tanggal Kedaluwarsa',
                  value: formatGraveyardDate(item.expiryDate),
                  valueStyle: mono,
                  isLast: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: PnPalette.of(context).card,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: PnPalette.of(context).line, width: 1.5),
              boxShadow: [BoxShadow(color: PnPalette.of(context).shadow, offset: const Offset(4, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CATATAN TAMBAHAN',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.muted,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.notes.trim().isEmpty
                      ? 'Tidak ada catatan tambahan.'
                      : item.notes.trim(),
                  style: item.notes.trim().isEmpty
                      ? theme.textTheme.bodyMedium?.copyWith(
                          color: palette.muted,
                          fontStyle: FontStyle.italic,
                        )
                      : theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HighlightBox extends StatelessWidget {
  const _HighlightBox({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: PnPalette.of(context).card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: PnPalette.of(context).line, width: 1.5),
        boxShadow: [BoxShadow(color: PnPalette.of(context).shadow, offset: const Offset(4, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: palette.muted,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(color: accent, fontSize: 21),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    required this.valueStyle,
    this.isLast = false,
  });

  final String label;
  final String value;
  final TextStyle valueStyle;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: palette.muted)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: valueStyle.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
