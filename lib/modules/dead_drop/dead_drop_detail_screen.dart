import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../widgets/pn/print_border.dart';
import '../../widgets/pn/pn_page.dart';
import '../../widgets/pn/pn_widgets.dart';
import '../../theme/app_theme.dart';
import '../../screens/login_screen.dart';
import 'dead_drop_form_screen.dart';
import 'dead_drop_service.dart';
import 'models/food_listing.dart';

class DeadDropDetailScreen extends StatefulWidget {
  const DeadDropDetailScreen({super.key, required this.listingId});

  final int listingId;

  @override
  State<DeadDropDetailScreen> createState() => _DeadDropDetailScreenState();
}

class _DeadDropDetailScreenState extends State<DeadDropDetailScreen> {
  static const _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  late Future<FoodListing> _listing;
  bool _actionLoading = false;
  String? _actionError;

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

  String _formatDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = _months[local.month - 1];
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day $month ${local.year}, $hour:$minute';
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
        _listing = Future.value(updatedListing);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage(updatedListing))),
      );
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus listing?'),
        content: const Text('Yakin ingin menghapus listing ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('dd-confirm-delete'),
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

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final service = DeadDropService(context.read<ApiClient>());
      await service.deleteListing(widget.listingId);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('${listing.foodName} berhasil dihapus.')),
      );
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
    final palette = PnPalette.of(context);

    return PnScaffold(
      activeModule: 3,
      body: FutureBuilder<FoodListing>(
        future: _listing,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Detail makanan tidak bisa dimuat.'),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _reload,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            );
          }

          final listing = snapshot.data!;
          final username = api.user?.username;
          final isOwner = username != null && listing.owner == username;
          final isReserver = username != null && listing.reservedBy == username;

          return PnPageList(
            children: [
              Text('Detail makanan', style: PnType.label(context, color: palette.ember, size: 12)),
              const SizedBox(height: 8),
              Text(
                listing.foodName,
                style: PnType.heading(context, size: 34),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  PnBadge(
                    label: 'Status: ${listing.statusLabel}',
                    color: switch (listing.status) {
                      'reserved' => palette.ember,
                      'claimed' => palette.hex,
                      _ => palette.ecto,
                    },
                    uppercase: false,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('Dibagikan oleh: ${listing.owner}', style: _meta(context)),
              if (listing.reservedBy != null)
                Text('Direservasi oleh: ${listing.reservedBy}', style: _meta(context)),
              if (listing.claimedAt != null)
                Text('Selesai pada: ${_formatDateTime(listing.claimedAt!)}', style: _meta(context)),
              const SizedBox(height: 16),
              Card(
                margin: EdgeInsets.zero,
                shape: PrintBorder(
                  side: BorderSide(color: palette.line, width: 1.5),
                  radius: 8,
                  shadowOffset: 4,
                  shadowColor: palette.shadow,
                  accent: palette.ember,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Kondisi dan deskripsi', style: _sectionLabel(context)),
                      const SizedBox(height: 4),
                      Text(listing.description),
                      const SizedBox(height: 16),
                      Text('Lokasi penjemputan', style: _sectionLabel(context)),
                      const SizedBox(height: 4),
                      Text(listing.pickupLocation),
                      const SizedBox(height: 16),
                      Text('Jadwal penjemputan', style: _sectionLabel(context)),
                      const SizedBox(height: 4),
                      Text(_formatDateTime(listing.pickupTime)),
                      const SizedBox(height: 16),
                      Text('Catatan titik temu', style: _sectionLabel(context)),
                      const SizedBox(height: 4),
                      Text(listing.pickupNotes),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (_actionError != null) ...[
                Text(
                  _actionError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                const SizedBox(height: 8),
              ],
              if (_actionLoading)
                const Center(child: CircularProgressIndicator())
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
                    foregroundColor: Theme.of(context).colorScheme.error,
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.error,
                    ),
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
                  onPressed: () => _runListingAction(
                    (service) => service.cancelReservation(widget.listingId),
                    successMessage: (updated) =>
                        'Reservasi untuk ${updated.foodName} berhasil dibatalkan.',
                  ),
                  child: const Text('Batalkan reservasi'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

TextStyle _sectionLabel(BuildContext context) => AppTheme.mono(context).copyWith(
      color: PnPalette.of(context).ember,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.6,
    );

TextStyle _meta(BuildContext context) => AppTheme.mono(context).copyWith(
      color: PnPalette.of(context).muted,
      fontSize: 11,
    );
