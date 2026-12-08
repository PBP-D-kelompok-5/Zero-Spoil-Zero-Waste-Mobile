import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pn/pn_widgets.dart';
import '../../widgets/login_required.dart';
import 'death_clock_service.dart';
import 'models/pantry_item.dart';
import 'models/pantry_summary.dart';
import 'pantry_item_detail_screen.dart';
import 'pantry_item_form_screen.dart';
import 'widgets/pantry_item_card.dart';

/// Modul 1 · Pantry Death Clock, milik Michael Evan.
///
/// Daftar bahan (`GET /api/death-clock/items/`) dengan filter status, pencarian, dan
/// jumlah per status (`GET summary/`). Ketuk kartu untuk detail dan aksi; tombol
/// "Tambah bahan" membuka form. Data bersifat pribadi, jadi tamu diminta masuk dulu.
class DeathClockScreen extends StatelessWidget {
  const DeathClockScreen({super.key});

  static const title = 'Pantry Death Clock';

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.select<ApiClient, bool>((api) => api.isLoggedIn);
    if (loggedIn) return const PantryListView();
    return Scaffold(
      appBar: AppBar(title: const Text(title)),
      body: const LoginRequired(
        message: 'Data modul ini bersifat pribadi. Masuk dulu untuk melihatnya.',
      ),
    );
  }
}

class PantryListView extends StatefulWidget {
  const PantryListView({super.key});

  @override
  State<PantryListView> createState() => _PantryListViewState();
}

class _PantryListViewState extends State<PantryListView> {
  /// null = semua bahan aktif (default situs web).
  static const List<PantryStatus?> _filters = [
    null,
    PantryStatus.flatlining,
    PantryStatus.critical,
    PantryStatus.stable,
    PantryStatus.resurrected,
  ];

  final _search = TextEditingController();
  PantryStatus? _status;
  String _query = '';
  late Future<List<PantryItem>> _items;
  PantrySummary? _summary;
  bool _seeding = false;

  DeathClockService get _service => DeathClockService(context.read<ApiClient>());

  @override
  void initState() {
    super.initState();
    _items = _load();
    _loadSummary();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<List<PantryItem>> _load() => _service.fetchItems(status: _status, query: _query);

  /// Angka di chip hanya pelengkap: kalau gagal dimuat, chip tampil tanpa angka.
  Future<void> _loadSummary() async {
    final service = _service;
    try {
      final summary = await service.fetchSummary();
      if (mounted) setState(() => _summary = summary);
    } on ApiException {
      if (mounted) setState(() => _summary = null);
    }
  }

  // Blok {} (bukan =>) supaya setState tidak mengembalikan Future; Flutter menolaknya di mode debug.
  void _reload() {
    setState(() {
      _items = _load();
    });
  }

  /// Muat ulang daftar dan angka ringkasan, mis. setelah menambah, mengubah, atau menghapus.
  Future<void> _refresh() async {
    final items = _load();
    setState(() {
      _items = items;
    });
    final summary = _loadSummary();
    try {
      await items;
    } on ApiException {
      // Pesan error ditampilkan oleh FutureBuilder.
    }
    await summary;
  }

  void _selectStatus(PantryStatus? status) {
    if (status == _status) return;
    _status = status;
    _reload();
  }

  void _submitSearch(String value) {
    _query = value.trim();
    _reload();
  }

  Future<void> _openForm() async {
    final created = await Navigator.of(context).push<PantryItem>(
      MaterialPageRoute(builder: (_) => const PantryItemFormScreen()),
    );
    if (created != null && mounted) await _refresh();
  }

  Future<void> _openDetail(PantryItem item) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => PantryItemDetailScreen(item: item)),
    );
    // Detail bisa mengubah jumlah, status, atau menghapus bahan.
    if (mounted) await _refresh();
  }

  Future<void> _seedDemo() async {
    final service = _service;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _seeding = true);
    try {
      final created = await service.seedDemo();
      messenger.showSnackBar(
        SnackBar(content: Text('$created bahan contoh ditambahkan. Silakan dicoba!')),
      );
      if (mounted) await _refresh();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(deathClockErrorText(error))));
    } finally {
      if (mounted) setState(() => _seeding = false);
    }
  }

  String _chipLabel(PantryStatus? status) {
    final label = status?.label ?? 'Semua aktif';
    final summary = _summary;
    if (summary == null) return label;
    final count = status == null ? summary.active : summary.count(status);
    return '$label · $count';
  }

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text(DeathClockScreen.title)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('death-clock-add'),
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Tambah bahan'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              key: const Key('death-clock-search'),
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: _submitSearch,
              decoration: InputDecoration(
                hintText: 'Cari nama bahan atau catatan…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          _submitSearch('');
                        },
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 56,
            child: ListView.separated(
              key: const Key('death-clock-chips'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: _filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final status = _filters[index];
                return ChoiceChip(
                  key: Key('death-clock-chip-${status?.code ?? 'ALL'}'),
                  label: Text(_chipLabel(status)),
                  selected: _status == status,
                  selectedColor: palette.highlight(status?.tone ?? PnTone.ecto),
                  onSelected: (_) => _selectStatus(status),
                );
              },
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: FutureBuilder<List<PantryItem>>(
                future: _items,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    final error = snapshot.error;
                    return _MessageList(
                      icon: Icons.cloud_off,
                      message: error is ApiException
                          ? error.message
                          : 'Data tidak bisa dimuat.',
                      action: OutlinedButton(
                        key: const Key('death-clock-retry'),
                        onPressed: _refresh,
                        child: const Text('Coba lagi'),
                      ),
                    );
                  }
                  final items = snapshot.data ?? const <PantryItem>[];
                  if (items.isEmpty) return _buildEmpty();
                  return ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    // Ruang bawah supaya kartu terakhir tidak tertutup tombol tambah.
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => PantryItemCard(
                      key: Key('death-clock-item-${items[index].id}'),
                      item: items[index],
                      onTap: () => _openDetail(items[index]),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    final summary = _summary;
    final filtered = _status != null || _query.isNotEmpty;
    // Tombol data contoh hanya untuk inventaris yang benar-benar kosong (aturan server).
    final emptyInventory =
        summary != null && summary.active + summary.count(PantryStatus.resurrected) == 0;
    if (filtered) {
      return const _MessageList(
        icon: Icons.search_off,
        message: 'Tidak ada bahan yang cocok dengan filter ini.',
      );
    }
    return _MessageList(
      icon: Icons.inventory_2_outlined,
      message: emptyInventory
          ? 'Inventarismu masih kosong. Tambahkan bahan pertamamu, atau isi data contoh untuk mencoba semua fitur.'
          : 'Tidak ada bahan aktif. Bahan yang sudah diolah ada di filter Resurrected.',
      action: emptyInventory
          ? OutlinedButton.icon(
              key: const Key('death-clock-seed'),
              onPressed: _seeding ? null : _seedDemo,
              icon: const Icon(Icons.auto_awesome),
              label: Text(_seeding ? 'Mengisi…' : 'Isi 50 bahan contoh'),
            )
          : null,
    );
  }
}

/// Pesan kosong/error yang tetap bisa ditarik untuk refresh.
class _MessageList extends StatelessWidget {
  const _MessageList({required this.icon, required this.message, this.action});

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 96),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(
              children: [
                PnHalftone(illustration: 'death_clock', color: PnPalette.of(context).ecto, size: 96, icon: icon),
                const SizedBox(height: 16),
                Text(message, style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
                if (action != null) ...[
                  const SizedBox(height: 16),
                  action!,
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
