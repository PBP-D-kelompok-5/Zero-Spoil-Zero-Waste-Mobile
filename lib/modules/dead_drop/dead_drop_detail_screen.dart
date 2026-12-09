import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../screens/login_screen.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pn/pn_page.dart';
import 'dead_drop_form_screen.dart';
import 'dead_drop_service.dart';
import 'models/food_listing.dart';
import 'widgets/dead_drop_ui.dart';

class DeadDropDetailScreen extends StatefulWidget {
  const DeadDropDetailScreen({super.key, required this.listingId});

  final int listingId;

  @override
  State<DeadDropDetailScreen> createState() => _DeadDropDetailScreenState();
}

class _DeadDropDetailScreenState extends State<DeadDropDetailScreen> {
  late Future<FoodListing> _listing;
  bool _actionLoading = false;
  String? _actionError;
  String? _changedStatus;

  @override
  void initState() {
    super.initState();
    _listing = _loadListing();
  }

  Future<FoodListing> _loadListing() {
    final api = context.read<ApiClient>();
    return DeadDropService(api).fetchListing(widget.listingId);
  }

  void _reload() {
    setState(() {
      _actionError = null;
      _listing = _loadListing();
    });
  }

  Future<void> _runListingAction(
    Future<FoodListing> Function(DeadDropService service) action, {
    required String Function(FoodListing listing) successMessage,
  }) async {
    setState(() {
      _actionLoading = true;
      _actionError = null;
    });

    try {
      final service = DeadDropService(context.read<ApiClient>());
      final updatedListing = await action(service);
      if (!mounted) return;
      setState(() {
        _changedStatus = updatedListing.status;
        _listing = Future.value(updatedListing);
      });
      showDeadDropSnackBar(context, successMessage(updatedListing));
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _actionError = error.message;
      });
    } finally {
      if (mounted) {
        setState(() {
          _actionLoading = false;
        });
      }
    }
  }

  Future<void> _openLogin() async {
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
    }
  }

  Future<void> _openEdit(FoodListing listing) async {
    final updated = await Navigator.of(context).push<FoodListing>(
      MaterialPageRoute<FoodListing>(
        builder: (_) => DeadDropFormScreen(listing: listing),
      ),
    );
    if (!mounted || updated == null) return;
    setState(() {
      _actionError = null;
      _listing = Future.value(updated);
    });
  }

  Future<void> _confirmAndDelete(FoodListing listing) async {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(color: palette.blood, width: 1.5),
        ),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: palette.blood),
            const SizedBox(width: 8),
            const Expanded(child: Text('Hapus listing?')),
          ],
        ),
        content: const Text('Yakin ingin menghapus listing ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('dd-confirm-delete'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              backgroundColor: palette.blood,
              foregroundColor: theme.colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _actionLoading = true;
      _actionError = null;
    });

    final navigator = Navigator.of(context);
    try {
      final service = DeadDropService(context.read<ApiClient>());
      await service.deleteListing(widget.listingId);
      if (!mounted) return;
      showDeadDropSnackBar(context, '${listing.foodName} berhasil dihapus.');
      navigator.pop();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _actionError = error.message;
        _actionLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _actionError = 'Listing tidak dapat dihapus.';
        _actionLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = context.watch<ApiClient>();
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);

    return PopScope<String>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (navigator.canPop()) {
          navigator.pop(_changedStatus);
        }
      },
      child: PnScaffold(
        activeModule: 3,
        body: FutureBuilder<FoodListing>(
          future: _listing,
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
                          const Text('Detail makanan tidak bisa dimuat.'),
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

            final listing = snapshot.data!;
            final username = api.user?.username;
            final isOwner = username != null && listing.owner == username;
            final isReserver =
                username != null && listing.reservedBy == username;
            final accent = deadDropStatusColor(palette, listing.status);

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                Text(
                  'Detail makanan',
                  style: PnType.label(context, color: palette.ember, size: 12),
                ),
                const SizedBox(height: 8),
                // Hero card
                Card(
                  margin: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                    side: BorderSide(color: accent, width: 1.5),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    deadDropStatusEyebrow(listing.status),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: palette.muted,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.9,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    listing.foodName,
                                    style: theme.textTheme.headlineSmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            DeadDropStatusBadge(
                              status: listing.status,
                              fallbackLabel: listing.statusLabel,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          listing.description,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                // Metadata card
                Card(
                  margin: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                    side: BorderSide(
                      color: theme.colorScheme.outlineVariant.withValues(
                        alpha: 0.7,
                      ),
                      width: 1.5,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'INFO PENJEMPUTAN',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.frost,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.9,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _DetailInfoRow(
                          icon: Icons.location_on_outlined,
                          label: 'Lokasi penjemputan',
                          value: listing.pickupLocation,
                        ),
                        const SizedBox(height: 12),
                        _DetailInfoRow(
                          icon: Icons.schedule,
                          label: 'Jadwal penjemputan',
                          value: formatDeadDropDateTime(listing.pickupTime),
                        ),
                        const SizedBox(height: 12),
                        _DetailInfoRow(
                          icon: Icons.notes_outlined,
                          label: 'Catatan titik temu',
                          value: listing.pickupNotes,
                        ),
                        const SizedBox(height: 12),
                        _DetailInfoRow(
                          icon: Icons.explore_outlined,
                          label: 'Koordinat',
                          value: '${listing.latitude}, ${listing.longitude}',
                          valueStyle: AppTheme.mono(context).copyWith(
                            color: palette.frost,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Divider(
                          height: 1,
                          color: theme.colorScheme.outlineVariant.withValues(
                            alpha: 0.5,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _DetailActorRow(
                          icon: Icons.person_outline,
                          text: 'Dibagikan oleh: ${listing.owner}',
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        if (listing.reservedBy != null) ...[
                          const SizedBox(height: 8),
                          _DetailActorRow(
                            icon: Icons.bookmark_added_outlined,
                            text: 'Direservasi oleh: ${listing.reservedBy}',
                            color: palette.ember,
                            fontWeight: FontWeight.w600,
                          ),
                        ],
                        if (listing.claimedAt != null) ...[
                          const SizedBox(height: 8),
                          _DetailActorRow(
                            icon: Icons.check_circle_outline,
                            text:
                                'Selesai pada: ${formatDeadDropDateTime(listing.claimedAt!)}',
                            color: palette.hex,
                            fontWeight: FontWeight.w600,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (_actionError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: palette.blood.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: palette.blood, width: 1.5),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: palette.blood,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _actionError!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: palette.blood,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (_actionLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (listing.status == 'claimed')
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: palette.hex.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: palette.hex, width: 1.5),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          color: palette.hex,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Listing selesai dibagikan',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: palette.hex,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (!api.isLoggedIn && listing.status == 'available')
                  FilledButton(
                    onPressed: _openLogin,
                    child: const Text('Masuk untuk reservasi'),
                  )
                else if (api.isLoggedIn &&
                    listing.status == 'available' &&
                    !isOwner)
                  FilledButton(
                    onPressed: () => _runListingAction(
                      (service) => service.reserveListing(widget.listingId),
                      successMessage: (updated) =>
                          'Reservasi untuk ${updated.foodName} berhasil dibuat.',
                    ),
                    child: const Text('Reservasi makanan'),
                  )
                else if (isOwner && listing.status == 'available') ...[
                  OutlinedButton(
                    key: const Key('dd-detail-edit'),
                    onPressed: () => _openEdit(listing),
                    child: const Text('Edit'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    key: const Key('dd-detail-delete'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.blood,
                      side: BorderSide(color: palette.blood, width: 1.5),
                    ),
                    onPressed: () => _confirmAndDelete(listing),
                    child: const Text('Hapus listing'),
                  ),
                ] else if (api.isLoggedIn &&
                    listing.status == 'reserved' &&
                    (isOwner || isReserver)) ...[
                  if (isOwner) ...[
                    FilledButton(
                      onPressed: () => _runListingAction(
                        (service) => service.claimListing(widget.listingId),
                        successMessage: (updated) =>
                            '${updated.foodName} berhasil ditandai sebagai sudah diklaim.',
                      ),
                      child: const Text('Tandai diklaim'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      key: const Key('dd-detail-edit'),
                      onPressed: () => _openEdit(listing),
                      child: const Text('Edit'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.blood,
                      side: BorderSide(color: palette.blood, width: 1.5),
                    ),
                    onPressed: () => _runListingAction(
                      (service) => service.cancelReservation(widget.listingId),
                      successMessage: (updated) =>
                          'Reservasi untuk ${updated.foodName} berhasil dibatalkan.',
                    ),
                    child: const Text('Batalkan reservasi'),
                  ),
                ],
              ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  const _DetailInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueStyle,
  });

  final IconData icon;
  final String label;
  final String value;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 18, color: palette.muted),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: palette.muted,
                ),
              ),
              const SizedBox(height: 2),
              Text(value, style: valueStyle ?? theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}

class _DetailActorRow extends StatelessWidget {
  const _DetailActorRow({
    required this.icon,
    required this.text,
    required this.color,
    this.fontWeight,
  });

  final IconData icon;
  final String text;
  final Color color;
  final FontWeight? fontWeight;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: color,
              fontWeight: fontWeight,
            ),
          ),
        ),
      ],
    );
  }
}
