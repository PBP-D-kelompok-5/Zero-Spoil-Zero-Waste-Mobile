import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../screens/login_screen.dart';
import 'dead_drop_service.dart';
import 'models/food_listing.dart';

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
      _listing = _loadListing();
    });
  }

  Future<void> _changeReservation({required bool cancel}) async {
    setState(() {
      _actionLoading = true;
      _actionError = null;
    });

    try {
      final service = DeadDropService(context.read<ApiClient>());
      final updatedListing = cancel
          ? await service.cancelReservation(widget.listingId)
          : await service.reserveListing(widget.listingId);
      if (!mounted) return;
      setState(() {
        _listing = Future.value(updatedListing);
      });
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

  void _openLogin() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const LoginScreen(popOnSuccess: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final api = context.watch<ApiClient>();

    return Scaffold(
      appBar: AppBar(title: const Text('Detail makanan')),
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

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                listing.foodName,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              Text('Kondisi dan deskripsi'),
              Text(listing.description),
              const SizedBox(height: 16),
              Text('Lokasi penjemputan'),
              Text(listing.pickupLocation),
              const SizedBox(height: 16),
              Text('Jadwal penjemputan'),
              Text(listing.pickupTime.toLocal().toString()),
              const SizedBox(height: 16),
              Text('Catatan titik temu'),
              Text(listing.pickupNotes),
              const SizedBox(height: 16),
              Text('Status: ${listing.statusLabel}'),
              Text('Dibagikan oleh: ${listing.owner}'),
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
                  listing.owner != api.user!.username)
                FilledButton(
                  onPressed: () => _changeReservation(cancel: false),
                  child: const Text('Reservasi makanan'),
                )
              else if (api.isLoggedIn &&
                  listing.status == 'reserved' &&
                  (listing.owner == api.user!.username ||
                      listing.reservedBy == api.user!.username))
                OutlinedButton(
                  onPressed: () => _changeReservation(cancel: true),
                  child: const Text('Batalkan reservasi'),
                ),
            ],
          );
        },
      ),
    );
  }
}
