import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/login_required.dart';
import '../../widgets/pn/pn_page.dart';
import '../../widgets/pn/pn_widgets.dart';
import '../graveyard/bury_item_screen.dart';
import '../graveyard/graveyard_screen.dart';
import '../graveyard/models/graveyard_item.dart';
import 'death_clock_service.dart';
import 'models/pantry_choices.dart';
import 'models/pantry_item.dart';
import 'models/pantry_summary.dart';
import 'pantry_item_detail_screen.dart';
import 'pantry_item_form_screen.dart';
import 'widgets/pantry_item_card.dart';

/// Modul 1 · Pantry Death Clock, milik Michael Evan.
///
/// Susunan halaman mengikuti `templates/death_clock/pantry_list.html` di situs:
/// hero + tombol tambah, ubin jumlah per status (ketuk untuk memfilter), panel
/// filter (cari, status, kategori, tempat simpan), catatan bahan flatlining,
/// lalu kartu bahan dengan aksi langsung. Data bersifat pribadi, jadi tamu
/// diminta masuk dulu.
class DeathClockScreen extends StatelessWidget {
  const DeathClockScreen({super.key});

  static const title = 'Pantry Death Clock';

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.select<ApiClient, bool>((api) => api.isLoggedIn);
    if (loggedIn) return const PantryListView();
    return const PnScaffold(
      activeModule: 1,
      body: LoginRequired(
        title: 'Setiap bahan punya detak terakhir.',
        highlight: 'detak terakhir.',
        message: 'Death Clock mencatat isi kulkas dan rak dapurmu, lalu mengurutkannya dari yang paling dekat '
            'kedaluwarsa. Inventaris bersifat privat. Masuk dulu untuk mulai mencatat.',
        aside: _StatusGuide(),
      ),
    );
  }
}

/// Kartu "Cara membaca status" di halaman tamu situs.
class _StatusGuide extends StatelessWidget {
  const _StatusGuide();

  static const _rows = [
    (PantryStatus.flatlining, 'Kedaluwarsa hari ini atau sudah lewat. Olah sekarang atau cek kondisinya.'),
    (PantryStatus.critical, 'Sisa 1–3 hari. Masukkan ke rencana masak terdekat.'),
    (PantryStatus.stable, 'Masih lebih dari 3 hari. Aman disimpan dulu.'),
    (PantryStatus.resurrected, 'Sudah diolah atau dikonsumsi. Satu bahan batal jadi sampah.'),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('CARA MEMBACA STATUS', style: PnType.label(context, color: palette.ecto, size: 12)),
            for (final (status, text) in _rows) ...[
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 112,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: PnBadge(label: status.label, color: palette.tone(status.tone)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(text, style: theme.textTheme.bodySmall?.copyWith(fontSize: 14))),
                ],
              ),
            ],
          ],
        ),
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
  static const _tileHints = {
    PantryStatus.flatlining: 'Hari ini atau sudah lewat',
    PantryStatus.critical: 'Sisa 1–3 hari',
    PantryStatus.stable: 'Lebih dari 3 hari',
    PantryStatus.resurrected: 'Sudah diolah',
  };

  final _search = TextEditingController();

  // Filter yang sedang dipakai daftar.
  PantryStatus? _status;
  String _query = '';
  String? _category;
  String? _storage;

  // Pilihan di panel filter yang belum diterapkan.
  PantryStatus? _draftStatus;
  String? _draftCategory;
  String? _draftStorage;

  List<PantryItem>? _items;
  Object? _error;
  bool _loading = true;
  PantrySummary? _summary;
  bool _seeding = false;
  final Set<int> _busyItems = {};

  DeathClockService get _service => DeathClockService(context.read<ApiClient>());

  bool get _filtered => _status != null || _query.isNotEmpty || _category != null || _storage != null;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadItems() async {
    final service = _service;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await service.fetchItems(
        status: _status,
        query: _query,
        category: _category,
        storage: _storage,
      );
      if (mounted) setState(() => _items = items);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Angka ubin hanya pelengkap: kalau gagal dimuat, ubin tampil tanpa angka.
  Future<void> _loadSummary() async {
    final service = _service;
    try {
      final summary = await service.fetchSummary();
      if (mounted) setState(() => _summary = summary);
    } on ApiException {
      if (mounted) setState(() => _summary = null);
    }
  }

  /// Muat ulang daftar dan angka ringkasan, mis. setelah menambah, mengubah, atau menghapus.
  Future<void> _refresh() async {
    await Future.wait([_loadItems(), _loadSummary()]);
  }

  void _syncDrafts() {
    _draftStatus = _status;
    _draftCategory = _category;
    _draftStorage = _storage;
  }

  /// Ketuk ubin: filter status itu; ketuk lagi untuk kembali ke semua bahan aktif.
  void _selectStatus(PantryStatus? status) {
    _status = status == _status ? null : status;
    _syncDrafts();
    _loadItems();
  }

  void _applyFilters() {
    FocusScope.of(context).unfocus();
    _status = _draftStatus;
    _category = _draftCategory;
    _storage = _draftStorage;
    _query = _search.text.trim();
    _loadItems();
  }

  void _resetFilters() {
    FocusScope.of(context).unfocus();
    _search.clear();
    _status = null;
    _category = null;
    _storage = null;
    _query = '';
    _syncDrafts();
    _loadItems();
  }

  void _showMessage(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  Future<void> _openForm([PantryItem? item]) async {
    final saved = await Navigator.of(context).push<PantryItem>(
      MaterialPageRoute(builder: (_) => PantryItemFormScreen(item: item)),
    );
    if (saved != null && mounted) await _refresh();
  }

  Future<void> _openDetail(PantryItem item) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => PantryItemDetailScreen(item: item)),
    );
    // Detail bisa mengubah jumlah, status, atau menghapus bahan.
    if (mounted) await _refresh();
  }

  void _replace(PantryItem item) {
    final items = _items;
    if (items == null) return;
    setState(() => _items = [for (final it in items) it.id == item.id ? item : it]);
  }

  Future<void> _runOnItem(PantryItem item, Future<void> Function() action) async {
    if (_busyItems.contains(item.id)) return;
    setState(() => _busyItems.add(item.id));
    try {
      await action();
    } catch (error) {
      _showMessage(deathClockErrorText(error));
    } finally {
      if (mounted) setState(() => _busyItems.remove(item.id));
    }
  }

  Future<void> _changeQuantity(PantryItem item, int delta) => _runOnItem(item, () async {
        final updated = await _service.changeQuantity(item.id, delta);
        _replace(updated);
      });

  Future<void> _toggleResurrected(PantryItem item) => _runOnItem(item, () async {
        final service = _service;
        final revive = item.isResurrected;
        final updated = revive ? await service.revive(item.id) : await service.resurrect(item.id);
        _showMessage(
          revive ? '${updated.name} kembali ke inventaris.' : '${updated.name} sudah diolah. Satu bahan selamat!',
        );
        await _refresh();
      });

  Future<void> _bury(PantryItem item) async {
    final navigator = Navigator.of(context);
    final buried = await navigator.push<GraveyardItem>(
      MaterialPageRoute<GraveyardItem>(builder: (_) => BuryItemScreen(pantryItem: item)),
    );
    if (buried == null || !mounted) return;
    _showMessage(
      '${buried.name} dipindahkan ke Graveyard.',
      action: SnackBarAction(
        label: 'Lihat Graveyard',
        onPressed: () => navigator.push(MaterialPageRoute<void>(builder: (_) => const GraveyardScreen())),
      ),
    );
    await _refresh();
  }

  Future<void> _delete(PantryItem item) async {
    final confirmed = await confirmPantryDelete(context, item.name);
    if (confirmed != true || !mounted) return;
    await _runOnItem(item, () async {
      await _service.deleteItem(item.id);
      _showMessage('${item.name} dihapus dari inventaris.');
      await _refresh();
    });
  }

  Future<void> _seedDemo() async {
    final service = _service;
    setState(() => _seeding = true);
    try {
      final created = await service.seedDemo();
      _showMessage('$created bahan contoh ditambahkan. Silakan dicoba!');
      if (mounted) await _refresh();
    } catch (error) {
      _showMessage(deathClockErrorText(error));
    } finally {
      if (mounted) setState(() => _seeding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    final items = _items;
    final flatlining = summary?.count(PantryStatus.flatlining) ?? 0;
    final showAlert = flatlining > 0 && (_status == null || _status == PantryStatus.flatlining);

    return PnScaffold(
      activeModule: 1,
      body: PnPageList(
        onRefresh: _refresh,
        children: [
          PnHero(
            title: 'Setiap bahan punya detak terakhir.',
            highlight: 'detak terakhir.',
            lead: 'Bahan diurutkan dari yang paling dekat kedaluwarsa, jadi kamu tahu mana yang perlu diolah duluan.',
            actions: [
              FilledButton(
                key: const Key('death-clock-add'),
                onPressed: () => _openForm(),
                child: const Text('+ Tambah bahan'),
              ),
            ],
          ),
          const SizedBox(height: 32),
          PnTileGrid(
            key: const Key('death-clock-tiles'),
            children: [
              for (final status in _tileHints.keys)
                PnStatTile(
                  key: Key('death-clock-tile-${status.code}'),
                  label: status.label,
                  value: summary == null ? '–' : '${summary.count(status)}',
                  valueKey: Key('death-clock-count-${status.code}'),
                  hint: _tileHints[status],
                  tone: status.tone,
                  active: _status == status,
                  onTap: () => _selectStatus(status),
                ),
            ],
          ),
          const SizedBox(height: 22),
          _FilterPanel(
            search: _search,
            status: _draftStatus,
            category: _draftCategory,
            storage: _draftStorage,
            onStatus: (value) => setState(() => _draftStatus = value),
            onCategory: (value) => setState(() => _draftCategory = value),
            onStorage: (value) => setState(() => _draftStorage = value),
            onApply: _applyFilters,
            onReset: _resetFilters,
          ),
          const SizedBox(height: 28),
          if (showAlert) ...[
            PnAlert(
              key: const Key('death-clock-alert'),
              tone: PnTone.blood,
              title: '$flatlining bahan flatlining.',
              message: 'Olah hari ini, atau cek kondisinya dulu. Kalau ragu soal keamanannya, jangan dicicipi.',
            ),
            const SizedBox(height: 24),
          ],
          PnSectionHeader(
            title: _status == PantryStatus.resurrected ? 'Sudah diselamatkan' : 'Inventaris aktif',
            trailing: items == null ? null : '${items.length} bahan${_filtered ? ' cocok dengan filter' : ''}',
          ),
          const SizedBox(height: 16),
          ..._buildList(context),
          const SizedBox(height: 32),
          Text(
            'Tanggal bertanda ≈ adalah perkiraan otomatis dari kategori dan tempat simpan. Perkiraan dan sisa hari '
            'di sini bukan jaminan keamanan pangan: ikuti label kemasan, dan jangan mencicipi makanan untuk mengecek '
            'apakah masih aman.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12, color: PnPalette.of(context).muted),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildList(BuildContext context) {
    final items = _items;
    if (_loading && items == null) {
      return const [Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))];
    }
    final error = _error;
    if (error != null) {
      return [
        _EmptyCard(
          title: 'Data tidak bisa dimuat',
          message: error is ApiException ? error.message : 'Data tidak bisa dimuat.',
          actions: [
            OutlinedButton(
              key: const Key('death-clock-retry'),
              onPressed: _refresh,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ];
    }
    if (items == null || items.isEmpty) return [_buildEmpty()];
    return [
      if (_loading) const LinearProgressIndicator(),
      for (final item in items) ...[
        PantryItemCard(
          key: Key('death-clock-item-${item.id}'),
          item: item,
          busy: _busyItems.contains(item.id),
          onTap: () => _openDetail(item),
          onQuantity: (delta) => _changeQuantity(item, delta),
          onResurrect: () => _toggleResurrected(item),
          onEdit: () => _openForm(item),
          onBury: () => _bury(item),
          onDelete: () => _delete(item),
        ),
        const SizedBox(height: 18),
      ],
    ];
  }

  Widget _buildEmpty() {
    final summary = _summary;
    // Tombol data contoh hanya untuk inventaris yang benar-benar kosong (aturan server).
    final emptyInventory =
        summary != null && summary.active + summary.count(PantryStatus.resurrected) == 0;
    final addButton = FilledButton(onPressed: () => _openForm(), child: const Text('+ Tambah bahan'));
    if (emptyInventory) {
      return _EmptyCard(
        title: 'Kulkasmu masih sepi',
        message: 'Inventarismu masih kosong. Catat bahan yang baru dibeli. Kalau tanggal kedaluwarsanya belum tahu, '
            'kosongkan saja, Death Clock akan memperkirakannya.',
        actions: [addButton],
        footer: Column(
          children: [
            Text('Ingin langsung mencoba semua fitur?',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: PnPalette.of(context).muted)),
            const SizedBox(height: 6),
            TextButton(
              key: const Key('death-clock-seed'),
              onPressed: _seeding ? null : _seedDemo,
              child: Text(_seeding ? 'Mengisi…' : 'Isi 50 bahan contoh'),
            ),
          ],
        ),
      );
    }
    if (_filtered) {
      final onlyFlatlining = _status == PantryStatus.flatlining && _query.isEmpty && _category == null && _storage == null;
      return _EmptyCard(
        title: onlyFlatlining ? 'Tidak ada yang flatlining.' : 'Tidak ada bahan yang cocok',
        message: onlyFlatlining
            ? 'Semua bahan aktif masih punya waktu. Pertahankan!'
            : 'Tidak ada bahan yang cocok dengan filter ini. Coba kata kunci atau filter lain.',
        actions: [
          OutlinedButton(onPressed: _resetFilters, child: const Text('Lihat semua bahan aktif')),
        ],
      );
    }
    return _EmptyCard(
      title: 'Inventaris kosong, tidak ada yang terbuang.',
      tone: PnTone.hex,
      message: 'Tidak ada bahan aktif. ${summary?.count(PantryStatus.resurrected) ?? 0} bahan sudah kamu '
          'selamatkan (lihat ubin Resurrected). Catat belanjaan berikutnya di sini.',
      actions: [addButton],
    );
  }
}

/// Konfirmasi hapus bahan; dipakai daftar dan halaman detail.
Future<bool?> confirmPantryDelete(BuildContext context, String name) => showDialog<bool>(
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
          FilledButton(
            key: const Key('dc-delete-confirm'),
            style: FilledButton.styleFrom(backgroundColor: PnPalette.of(context).blood),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

/// Panel filter situs (`dc-filter`): cari, status, kategori, tempat simpan.
class _FilterPanel extends StatelessWidget {
  const _FilterPanel({
    required this.search,
    required this.status,
    required this.category,
    required this.storage,
    required this.onStatus,
    required this.onCategory,
    required this.onStorage,
    required this.onApply,
    required this.onReset,
  });

  final TextEditingController search;
  final PantryStatus? status;
  final String? category;
  final String? storage;
  final ValueChanged<PantryStatus?> onStatus;
  final ValueChanged<String?> onCategory;
  final ValueChanged<String?> onStorage;
  final VoidCallback onApply;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('death-clock-search'),
              controller: search,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => onApply(),
              decoration: const InputDecoration(labelText: 'Cari', hintText: 'Nama bahan atau catatan…'),
            ),
            const SizedBox(height: 18),
            KeyedSubtree(
 key: ValueKey('death-clock-status-${status?.code}'),
 child: DropdownButtonFormField<PantryStatus?>(
              key: const Key('death-clock-status'),
              initialValue: status,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Status'),
              items: [
                const DropdownMenuItem<PantryStatus?>(value: null, child: Text('Semua aktif')),
                for (final s in PantryStatus.values)
                  DropdownMenuItem<PantryStatus?>(value: s, child: Text(s.label)),
              ],
              onChanged: onStatus,
            ),
),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: KeyedSubtree(
 key: ValueKey('death-clock-category-$category'),
 child: DropdownButtonFormField<String?>(
                    key: const Key('death-clock-category'),
                    initialValue: category,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('Semua')),
                      for (final c in PantryChoices.categories)
                        DropdownMenuItem<String?>(
                          value: c.code,
                          child: Text(c.label, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: onCategory,
                  ),
),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: KeyedSubtree(
 key: ValueKey('death-clock-storage-$storage'),
 child: DropdownButtonFormField<String?>(
                    key: const Key('death-clock-storage'),
                    initialValue: storage,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Tempat simpan'),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('Semua')),
                      for (final s in PantryChoices.storages)
                        DropdownMenuItem<String?>(
                          value: s.code,
                          child: Text(s.label, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: onStorage,
                  ),
),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    key: const Key('death-clock-apply'),
                    onPressed: onApply,
                    child: const Text('Terapkan'),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  key: const Key('death-clock-reset'),
                  onPressed: onReset,
                  child: const Text('Reset'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu keadaan kosong situs (`dc-empty`): judul Grenze, keterangan, tombol.
class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.title,
    required this.message,
    this.actions = const [],
    this.footer,
    this.tone,
  });

  final String title;
  final String message;
  final List<Widget> actions;
  final Widget? footer;
  final PnTone? tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
        child: Column(
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 21,
                color: tone == null ? null : palette.tone(tone!),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(fontSize: 14, color: palette.muted),
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 20),
              Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: actions),
            ],
            if (footer != null) ...[
              const SizedBox(height: 22),
              Divider(height: 1, color: palette.line.withValues(alpha: 0.6)),
              const SizedBox(height: 18),
              footer!,
            ],
          ],
        ),
      ),
    );
  }
}
