import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../widgets/pn/pn_page.dart';
import '../../widgets/pn/pn_widgets.dart';
import '../../widgets/pn/print_border.dart';
import '../../theme/app_theme.dart';
import '../../screens/login_screen.dart';
import 'dead_drop_detail_screen.dart';
import 'dead_drop_form_screen.dart';
import 'dead_drop_service.dart';
import 'models/food_listing.dart';
import 'widgets/dead_drop_map_card.dart';

class DeadDropScreen extends StatefulWidget {
  const DeadDropScreen({super.key, this.tileProvider});

  final TileProvider? tileProvider;

  @override
  State<DeadDropScreen> createState() => _DeadDropScreenState();
}

class _DeadDropScreenState extends State<DeadDropScreen> {
  static const _statuses = <String, String>{
    'available': 'Tersedia',
    'reserved': 'Reservasi',
    'claimed': 'Riwayat klaim',
  };

  String _activeStatus = 'available';
  late Future<List<FoodListing>> _listings;

  @override
  void initState() {
    super.initState();
    _listings = _loadListings();
  }

  Future<List<FoodListing>> _loadListings() {
    final api = context.read<ApiClient>();
    return DeadDropService(api).fetchListings(status: _activeStatus);
  }

  void _selectStatus(String status) {
    if (status == _activeStatus) return;

    setState(() {
      _activeStatus = status;
      _listings = _loadListings();
    });
  }

  void _reload() {
    setState(() {
      _listings = _loadListings();
    });
  }

  Future<void> _openDetail(int listingId) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DeadDropDetailScreen(listingId: listingId),
      ),
    );
    if (!mounted) return;
    _reload();
  }

  Future<void> _openCreateForm() async {
    final created = await Navigator.of(context).push<FoodListing>(
      MaterialPageRoute<FoodListing>(
        builder: (_) => const DeadDropFormScreen(),
      ),
    );
    if (!mounted || created == null) return;
    setState(() {
      _activeStatus = 'available';
      _listings = _loadListings();
    });
  }

  Future<void> _openLoginToShare() async {
    final api = context.read<ApiClient>();
    final wasLoggedIn = api.isLoggedIn;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const LoginScreen(popOnSuccess: true),
      ),
    );
    if (!mounted) return;
    if (!wasLoggedIn && api.isLoggedIn) {
      _reload();
      await _openCreateForm();
    }
  }

  /// Teks per status, sama dengan papan Dead Drop di situs.
  static const _sections = {
    'available': (
      eyebrow: 'SIAP DIJEMPUT',
      title: 'Makanan tersedia',
      lead: 'Temukan bahan makanan yang dibagikan di komunitas.',
      badge: 'tersedia',
      card: 'BAHAN MAKANAN',
      emptyTitle: 'Belum ada makanan tersedia',
      emptyText: 'Bagikan bahan berlebihmu agar tetangga sekitar bisa memanfaatkannya.',
    ),
    'reserved': (
      eyebrow: 'DALAM PROSES',
      title: 'Reservasi',
      lead: 'Listing yang kamu bagikan atau reservasi. Hanya kamu dan pihak terkait yang dapat melihatnya.',
      badge: 'reservasi',
      card: 'MENUNGGU PENJEMPUTAN',
      emptyTitle: 'Belum ada reservasi untukmu',
      emptyText: 'Temukan bahan makanan di halaman Tersedia, lalu reservasi yang ingin kamu ambil. '
          'Reservasi milikmu akan tersimpan di sini.',
    ),
    'claimed': (
      eyebrow: 'CATATAN SELESAI',
      title: 'Riwayat klaim',
      lead: 'Rekam jejak makanan yang berhasil dibagikan hingga selesai.',
      badge: 'selesai',
      card: 'BERHASIL DIBAGIKAN',
      emptyTitle: 'Belum ada riwayat klaim',
      emptyText: 'Makanan yang sudah selesai dibagikan akan tercatat di sini. '
          'Terus dukung berbagi pangan di komunitasmu.',
    ),
  };

  static const _descriptions = {
    'available': 'Bahan yang siap dijemput',
    'reserved': 'Listing milikmu dan reservasimu',
    'claimed': 'Berbagi yang sudah selesai',
  };

  PnTone _tone(String status) => switch (status) {
        'reserved' => PnTone.ember,
        'claimed' => PnTone.hex,
        _ => PnTone.ecto,
      };

  @override
  Widget build(BuildContext context) {
    final api = context.watch<ApiClient>();
    final section = _sections[_activeStatus]!;

    return PnScaffold(
      activeModule: 3,
      body: FutureBuilder<List<FoodListing>>(
        future: _listings,
        builder: (context, snapshot) {
          final done = snapshot.connectionState == ConnectionState.done;
          final listings = done && !snapshot.hasError ? (snapshot.data ?? const <FoodListing>[]) : null;
          final showMap = _activeStatus != 'claimed';
          return PnPageList(
            onRefresh: () async => _reload(),
            children: [
              PnHero(
                title: 'Berbagi bahan, dekatkan kebaikan.',
                highlight: 'dekatkan kebaikan.',
                tone: PnTone.frost,
                lead: 'Temukan bahan makanan berlebih di sekitar dan bantu agar tetap bermanfaat.',
                actions: [
                  if (api.isLoggedIn)
                    FilledButton(
                      key: const Key('dd-create-button'),
                      onPressed: _openCreateForm,
                      child: const Text('+ Bagikan makanan'),
                    )
                  else
                    FilledButton(
                      key: const Key('dd-guest-share-button'),
                      onPressed: _openLoginToShare,
                      child: const Text('Masuk untuk berbagi'),
                    ),
                ],
              ),
              const SizedBox(height: 32),
              for (final entry in _statuses.entries) ...[
                _SummaryCard(
                  key: Key('dd-status-${entry.key}'),
                  label: entry.value,
                  description: _descriptions[entry.key]!,
                  count: entry.key == _activeStatus ? listings?.length : null,
                  tone: _tone(entry.key),
                  active: entry.key == _activeStatus,
                  onTap: () => _selectStatus(entry.key),
                ),
                const SizedBox(height: 14),
              ],
              const SizedBox(height: 18),
              Text(section.eyebrow, style: PnType.label(context)),
              const SizedBox(height: 6),
              Text(section.title, style: PnType.heading(context)),
              const SizedBox(height: 8),
              Text(section.lead, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: PnPalette.of(context).muted)),
              if (listings != null) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: PnBadge(label: '${listings.length} ${section.badge}', color: PnPalette.of(context).tone(_tone(_activeStatus))),
                ),
              ],
              const SizedBox(height: 22),
              if (!done)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (snapshot.hasError)
                _EmptyBoard(
                  title: 'Listing tidak bisa dimuat.',
                  text: 'Periksa koneksi lalu coba lagi.',
                  action: OutlinedButton(onPressed: _reload, child: const Text('Coba lagi')),
                )
              else ...[
                if (showMap) ...[
                  DeadDropMapCard(
                    status: _activeStatus,
                    listings: listings!,
                    tileProvider: widget.tileProvider,
                    onSelectListing: (listing) => _openDetail(listing.id),
                  ),
                  const SizedBox(height: 22),
                ],
                if (listings!.isEmpty)
                  _EmptyBoard(
                    title: section.emptyTitle,
                    text: section.emptyText,
                    action: _activeStatus == 'available' && api.isLoggedIn
                        ? FilledButton(onPressed: _openCreateForm, child: const Text('Bagikan makanan pertama'))
                        : null,
                  )
                else
                  for (final listing in listings) ...[
                    _ListingCard(
                      listing: listing,
                      eyebrow: section.card,
                      tone: _tone(listing.status),
                      onTap: () => _openDetail(listing.id),
                    ),
                    const SizedBox(height: 18),
                  ],
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Kartu ringkasan status (`dd-summary-card`): judul Grenze, jumlah, keterangan.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    super.key,
    required this.label,
    required this.description,
    required this.count,
    required this.tone,
    required this.active,
    required this.onTap,
  });

  final String label;
  final String description;
  final int? count;
  final PnTone tone;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final theme = Theme.of(context);
    final color = palette.tone(tone);
    return Semantics(
      selected: active,
      button: true,
      child: Material(
        color: active ? Color.alphaBlend(color.withValues(alpha: 0.12), palette.card) : palette.card,
        shape: PrintBorder(
          side: BorderSide(color: active ? color : palette.line, width: 1.5),
          radius: 8,
          shadowOffset: 4,
          shadowColor: active ? color : palette.shadow,
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(label, style: theme.textTheme.titleLarge?.copyWith(fontSize: 19))),
                    if (count != null) PnBadge(label: '$count', color: color),
                  ],
                ),
                const SizedBox(height: 10),
                Text(description, style: theme.textTheme.bodySmall?.copyWith(fontSize: 13.5, color: palette.muted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu listing (`dd-listing-card`): label kecil, nama, status, deskripsi,
/// lalu rincian lokasi, waktu, catatan, dan pembagi.
class _ListingCard extends StatelessWidget {
  const _ListingCard({required this.listing, required this.eyebrow, required this.tone, required this.onTap});

  final FoodListing listing;
  final String eyebrow;
  final PnTone tone;
  final VoidCallback onTap;

  String _formatDateTime(DateTime value) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    final local = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(local.day)} ${months[local.month - 1]} ${local.year}, ${two(local.hour)}:${two(local.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final theme = Theme.of(context);
    final color = palette.tone(tone);
    final details = [
      ('Lokasi', listing.pickupLocation),
      ('Waktu jemput', _formatDateTime(listing.pickupTime)),
      if (listing.pickupNotes.trim().isNotEmpty) ('Catatan penjemputan', listing.pickupNotes),
      if (listing.status == 'reserved' && (listing.reservedBy ?? '').isNotEmpty)
        ('Reserver', listing.reservedBy!)
      else
        ('Dibagikan oleh', listing.owner),
    ];
    return Card(
      key: Key('dd-listing-${listing.id}'),
      margin: EdgeInsets.zero,
      shape: PrintBorder(
        side: BorderSide(color: palette.line, width: 1.5),
        radius: 8,
        shadowOffset: 5,
        shadowColor: palette.shadow,
        accent: color,
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(eyebrow, style: PnType.label(context, color: palette.muted)),
              const SizedBox(height: 6),
              Text(listing.foodName, style: theme.textTheme.headlineSmall?.copyWith(fontSize: 24)),
              const SizedBox(height: 10),
              PnBadge(label: listing.statusLabel, color: color),
              if (listing.description.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(listing.description, style: theme.textTheme.bodyMedium),
              ],
              for (final (label, value) in details) ...[
                const SizedBox(height: 12),
                Text(label, style: theme.textTheme.bodySmall?.copyWith(fontSize: 12.5, color: palette.muted)),
                const SizedBox(height: 2),
                Text(value, style: AppTheme.mono(context).copyWith(fontSize: 13, color: palette.ink)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyBoard extends StatelessWidget {
  const _EmptyBoard({required this.title, required this.text, this.action});

  final String title;
  final String text;
  final Widget? action;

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
            Text('✦', style: theme.textTheme.headlineSmall?.copyWith(color: palette.frost)),
            const SizedBox(height: 8),
            Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleLarge?.copyWith(fontSize: 20)),
            const SizedBox(height: 8),
            Text(text, textAlign: TextAlign.center, style: theme.textTheme.bodySmall?.copyWith(fontSize: 14, color: palette.muted)),
            if (action != null) ...[
              const SizedBox(height: 18),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
