import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../screens/login_screen.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pn/pn_page.dart';
import 'dead_drop_detail_screen.dart';
import 'dead_drop_form_screen.dart';
import 'dead_drop_service.dart';
import 'models/dead_drop_summary.dart';
import 'models/food_listing.dart';
import 'widgets/dead_drop_listing_card.dart';
import 'widgets/dead_drop_map_card.dart';
import 'widgets/dead_drop_ui.dart';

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
  DeadDropSummary? _summary;

  @override
  void initState() {
    super.initState();
    _listings = _loadListings();
    _refreshSummary();
  }

  Future<List<FoodListing>> _loadListings() {
    final api = context.read<ApiClient>();
    return DeadDropService(api).fetchListings(status: _activeStatus);
  }

  Future<void> _refreshSummary() async {
    try {
      final api = context.read<ApiClient>();
      final summary = await DeadDropService(api).fetchSummary();
      if (!mounted) return;
      setState(() => _summary = summary);
    } catch (_) {
      // Keep the board usable even if summary counts fail to load.
    }
  }

  void _selectStatus(String status) {
    if (status == _activeStatus) return;

    setState(() {
      _activeStatus = status;
      _listings = _loadListings();
    });
    _refreshSummary();
  }

  void _reload() {
    setState(() {
      _listings = _loadListings();
    });
    _refreshSummary();
  }

  Future<void> _refreshBoard() async {
    final future = _loadListings();
    setState(() {
      _listings = future;
    });
    await Future.wait([
      future.then<void>((_) {}, onError: (_) {}),
      _refreshSummary(),
    ]);
  }

  Future<void> _openDetail(int listingId) async {
    final nextStatus = await Navigator.of(context).push<String?>(
      MaterialPageRoute<String?>(
        builder: (_) => DeadDropDetailScreen(listingId: listingId),
      ),
    );
    if (!mounted) return;
    if (nextStatus != null && _statuses.containsKey(nextStatus)) {
      setState(() {
        _activeStatus = nextStatus;
        _listings = _loadListings();
      });
      _refreshSummary();
      return;
    }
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
    _refreshSummary();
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

  Widget _buildSectionIntro(BuildContext context, int itemCount) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final accent = deadDropStatusColor(palette, _activeStatus);

    final (eyebrow, heading, unit) = switch (_activeStatus) {
      'reserved' => ('DALAM PROSES', 'Reservasi aktif', 'reservasi'),
      'claimed' => ('CATATAN SELESAI', 'Makanan selesai dibagikan', 'selesai'),
      _ => ('SIAP DIJEMPUT', 'Makanan tersedia', 'tersedia'),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.muted,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 2),
                Text(heading, style: theme.textTheme.titleLarge),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: accent),
            ),
            child: Text(
              '$itemCount $unit',
              style: AppTheme.mono(context).copyWith(
                color: accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isLoggedIn) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);

    late final String symbol;
    late final String title;
    late final String description;
    String? ctaLabel;
    VoidCallback? ctaAction;

    switch (_activeStatus) {
      case 'reserved':
        symbol = '⌁';
        title = 'Belum ada reservasi untukmu';
        description =
            'Temukan bahan makanan di halaman Tersedia, lalu reservasi yang ingin kamu ambil.';
        ctaLabel = 'Jelajahi makanan tersedia';
        ctaAction = () => _selectStatus('available');
      case 'claimed':
        symbol = '↗';
        title = 'Belum ada riwayat klaim';
        description =
            'Makanan yang sudah selesai dibagikan akan tercatat di sini.';
        ctaLabel = 'Lihat makanan tersedia';
        ctaAction = () => _selectStatus('available');
      default:
        symbol = '✦';
        title = 'Belum ada makanan tersedia';
        description =
            'Bagikan bahan berlebihmu agar tetangga sekitar bisa memanfaatkannya.';
        if (isLoggedIn) {
          ctaLabel = 'Bagikan makanan pertama';
          ctaAction = _openCreateForm;
        }
    }

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              symbol,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: palette.frost,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
            if (ctaLabel != null && ctaAction != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                key: const Key('dd-empty-cta'),
                onPressed: ctaAction,
                child: Text(ctaLabel),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final api = context.watch<ApiClient>();
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);

    return PnScaffold(
      activeModule: 3,
      floatingActionButton: FloatingActionButton.extended(
        key: Key(
          api.isLoggedIn ? 'dd-create-button' : 'dd-guest-share-button',
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        backgroundColor: palette.ecto,
        foregroundColor: theme.colorScheme.onPrimary,
        onPressed: api.isLoggedIn ? _openCreateForm : _openLoginToShare,
        icon: Icon(api.isLoggedIn ? Icons.add : Icons.login),
        label: Text(
          api.isLoggedIn ? 'Bagikan makanan' : 'Masuk untuk berbagi',
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                for (final entry in _statuses.entries) ...[
                  if (entry.key != 'available') const SizedBox(width: 8),
                  Expanded(
                    child: _StatusSummaryTile(
                      key: Key('dd-status-tab-${entry.key}'),
                      status: entry.key,
                      label: entry.value,
                      count: _summary?.countFor(entry.key),
                      selected: _activeStatus == entry.key,
                      onTap: () => _selectStatus(entry.key),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<FoodListing>>(
              future: _listings,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                          side: BorderSide(color: palette.blood, width: 1.5),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: palette.blood,
                                size: 28,
                              ),
                              const SizedBox(height: 8),
                              const Text('Listing tidak bisa dimuat.'),
                              const SizedBox(height: 12),
                              OutlinedButton(
                                onPressed: _reload,
                                child: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }

                final listings = snapshot.data ?? [];
                final showMap = _activeStatus != 'claimed';

                return RefreshIndicator(
                  onRefresh: _refreshBoard,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 92),
                    children: [
                      _buildSectionIntro(context, listings.length),
                      if (showMap)
                        DeadDropMapCard(
                          status: _activeStatus,
                          listings: listings,
                          tileProvider: widget.tileProvider,
                          onSelectListing: (listing) => _openDetail(listing.id),
                        ),
                      if (listings.isEmpty)
                        _buildEmptyState(context, api.isLoggedIn)
                      else
                        ...listings.map(
                          (listing) => DeadDropListingCard(
                            listing: listing,
                            onTap: () => _openDetail(listing.id),
                          ),
                        ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: PnFooter(),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusSummaryTile extends StatelessWidget {
  const _StatusSummaryTile({
    super.key,
    required this.status,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String status;
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final accent = deadDropStatusColor(palette, status);
    final borderColor = selected
        ? accent
        : theme.colorScheme.outlineVariant.withValues(alpha: 0.7);

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? accent.withValues(alpha: 0.13)
            : theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(color: borderColor, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const Spacer(),
                    if (count != null)
                      Container(
                        key: Key('dd-status-count-$status'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '$count',
                          style: AppTheme.mono(context).copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
