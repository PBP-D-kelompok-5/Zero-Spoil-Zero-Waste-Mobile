import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pn/print_border.dart';
import '../../widgets/pn/pn_widgets.dart';
import '../graveyard/bury_item_screen.dart';
import '../graveyard/graveyard_screen.dart';
import '../graveyard/models/graveyard_item.dart';
import 'death_clock_service.dart';
import 'models/dates.dart';
import 'models/pantry_choices.dart';
import 'models/pantry_item.dart';
import 'pantry_item_form_screen.dart';
import 'widgets/quantity_stepper.dart';
import 'widgets/status_badge.dart';

/// Detail satu bahan beserta aksinya:
/// - tombol -/+ jumlah (`POST items/<id>/quantity/`), tampil seketika lalu dikirim berurutan;
/// - "Sudah diolah" / "Kembalikan ke inventaris" (`resurrect/`, `revive/`);
/// - ubah lewat form (`PUT items/<id>/`) dan hapus dengan konfirmasi (`DELETE`).
class PantryItemDetailScreen extends StatefulWidget {
  const PantryItemDetailScreen({super.key, required this.item});

  /// Data dari daftar, langsung ditampilkan tanpa menunggu server.
  final PantryItem item;

  @override
  State<PantryItemDetailScreen> createState() => _PantryItemDetailScreenState();
}

class _PantryItemDetailScreenState extends State<PantryItemDetailScreen> {
  late PantryItem _item;

  /// Jumlah yang ditampilkan. Berubah seketika saat tombol ditekan (optimistic UI),
  /// lalu disamakan dengan server setelah semua request jumlah selesai.
  late int _quantity;

  /// Request jumlah dikirim satu per satu supaya ketukan beruntun tidak saling balap.
  Future<void> _quantityQueue = Future.value();
  int _pendingQuantity = 0;
  Object? _quantityError;

  /// Aksi sudah diolah/kembalikan/hapus sedang berjalan.
  bool _busy = false;

  DeathClockService get _service => DeathClockService(context.read<ApiClient>());

  @override
  void initState() {
    super.initState();
    _item = widget.item;
    _quantity = _item.quantity;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _changeQuantity(int delta) {
    final next = math.max(
      PantryChoices.minQuantity,
      math.min(PantryChoices.maxQuantity, _quantity + delta),
    );
    if (next == _quantity) return;
    final service = _service;
    final id = _item.id;
    setState(() => _quantity = next);
    _pendingQuantity++;
    _quantityQueue = _quantityQueue.then((_) async {
      try {
        _item = await service.changeQuantity(id, delta);
      } catch (error) {
        _quantityError ??= error;
      }
      _pendingQuantity--;
      if (_pendingQuantity > 0) return;

      final error = _quantityError;
      _quantityError = null;
      if (error != null) {
        _showMessage(deathClockErrorText(error));
        // Server adalah sumber kebenaran: ambil ulang jumlah sebenarnya.
        try {
          _item = await service.fetchItem(id);
        } catch (_) {
          // Tetap pakai data terakhir yang dikonfirmasi server.
        }
      }
      if (mounted) setState(() => _quantity = _item.quantity);
    });
  }

  Future<void> _toggleResurrected() async {
    final service = _service;
    final revive = _item.isResurrected;
    setState(() => _busy = true);
    try {
      await _quantityQueue; // biarkan perubahan jumlah selesai dulu
      final item = revive
          ? await service.revive(_item.id)
          : await service.resurrect(_item.id);
      if (!mounted) return;
      setState(() {
        _item = item;
        _quantity = item.quantity;
      });
      _showMessage(
        revive
            ? '${item.name} kembali ke inventaris.'
            : '${item.name} sudah diolah. Satu bahan selamat!',
      );
    } catch (error) {
      _showMessage(deathClockErrorText(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit() async {
    await _quantityQueue;
    if (!mounted) return;
    final updated = await Navigator.of(context).push<PantryItem>(
      MaterialPageRoute(builder: (_) => PantryItemFormScreen(item: _item)),
    );
    if (updated == null || !mounted) return;
    setState(() {
      _item = updated;
      _quantity = updated.quantity;
    });
  }

  Future<void> _buryToGraveyard() async {
    await _quantityQueue;
    if (!mounted) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final buried = await navigator.push<GraveyardItem>(
      MaterialPageRoute<GraveyardItem>(
        builder: (_) => BuryItemScreen(pantryItem: _item),
      ),
    );
    if (buried == null || !mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${buried.name} dipindahkan ke Graveyard.'),
          action: SnackBarAction(
            label: 'Lihat Graveyard',
            onPressed: () => navigator.push(
              MaterialPageRoute<void>(
                builder: (_) => const GraveyardScreen(),
              ),
            ),
          ),
        ),
      );
    navigator.pop();
  }

  Future<void> _delete() async {
    final name = _item.name;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus bahan?'),
        content: Text('$name akan dihapus dari inventaris dan tidak bisa dikembalikan.'),
        actions: [
          TextButton(
            key: const Key('dc-delete-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            key: const Key('dc-delete-confirm'),
            style: TextButton.styleFrom(foregroundColor: PnPalette.of(context).blood),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final service = _service;
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    try {
      await _quantityQueue;
      await service.deleteItem(_item.id);
      _showMessage('$name dihapus dari inventaris.');
      navigator.pop();
    } catch (error) {
      _showMessage(deathClockErrorText(error));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final item = _item;
    final color = palette.tone(item.status.tone);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail bahan'),
        actions: [
          IconButton(
            key: const Key('dc-detail-edit'),
            tooltip: 'Ubah bahan',
            onPressed: _busy ? null : _edit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            key: const Key('dc-detail-delete'),
            tooltip: 'Hapus bahan',
            onPressed: _busy ? null : _delete,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Card(
            margin: EdgeInsets.zero,
            shape: PrintBorder(
              side: BorderSide(color: palette.line, width: 1.5),
              radius: 8,
              shadowOffset: 4,
              shadowColor: palette.shadow,
              accent: color,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          key: const Key('dc-detail-name'),
                          style: theme.textTheme.headlineMedium,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: StatusBadge(label: item.statusLabel, color: color),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.status.hint,
                    style: theme.textTheme.bodyMedium?.copyWith(color: palette.muted),
                  ),
                  const SizedBox(height: 14),
                  _CountdownPanel(item: item, color: color),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(child: Text('Jumlah', style: theme.textTheme.titleSmall)),
                  QuantityStepper(
                    quantity: _quantity,
                    unitLabel: item.unitLabel,
                    onChanged: _busy ? null : _changeQuantity,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(
                children: [
                  _InfoRow(label: 'Kategori', value: item.categoryLabel),
                  _InfoRow(label: 'Tempat simpan', value: item.storageLabel),
                  _InfoRow(label: 'Tanggal beli', value: displayDate(item.purchaseDate)),
                  _InfoRow(
                    label: item.expiryIsEstimate ? 'Perkiraan kedaluwarsa' : 'Kedaluwarsa',
                    value: item.expiryIsEstimate
                        ? '${displayDate(item.expiryDate)} (perkiraan)'
                        : displayDate(item.expiryDate),
                  ),
                  if (item.resurrectedAt case final resurrectedAt?)
                    _InfoRow(label: 'Diolah pada', value: displayDateTime(resurrectedAt)),
                  if (item.notes.isNotEmpty) _InfoRow(label: 'Catatan', value: item.notes),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          if (item.isResurrected)
            FilledButton.icon(
              key: const Key('dc-detail-resurrect'),
              onPressed: _busy ? null : _toggleResurrected,
              icon: const Icon(Icons.undo),
              label: const Text('Kembalikan ke inventaris'),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('dc-detail-resurrect'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: _busy ? null : _toggleResurrected,
                    icon: const Icon(Icons.auto_awesome),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Sudah diolah'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('dc-detail-graveyard'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.blood,
                      side: BorderSide(color: palette.blood, width: 1.5),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: _busy ? null : _buryToGraveyard,
                    icon: const Icon(Icons.delete_sweep_outlined),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Buang ke Graveyard'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Tandai bila bahan sudah dimasak atau dimakan. Bahan pindah ke filter Resurrected.',
              style: theme.textTheme.bodySmall?.copyWith(color: palette.muted),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

/// Sisa waktu dan meter sisa umur.
class _CountdownPanel extends StatelessWidget {
  const _CountdownPanel({required this.item, required this.color});

  final PantryItem item;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              item.isResurrected ? Icons.auto_awesome : Icons.hourglass_bottom,
              color: color,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                item.isResurrected ? 'Sudah diolah' : item.countdownLabel,
                key: const Key('dc-detail-countdown'),
                style: theme.textTheme.headlineSmall?.copyWith(color: color),
              ),
            ),
          ],
        ),
        if (!item.isResurrected) ...[
          const SizedBox(height: 12),
          PnMeter(value: item.lifePercent / 100, color: color, height: 14, semanticsLabel: 'Sisa umur'),
          const SizedBox(height: 6),
          Text(
            'Sisa umur ${item.lifePercent}%',
            style: AppTheme.mono(context).copyWith(color: palette.muted, fontSize: 11),
          ),
        ],
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: palette.line.withValues(alpha: 0.35))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: AppTheme.mono(context).copyWith(
                color: palette.muted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
              ),
            ),
          ),
          Expanded(child: Text(value, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }
}
