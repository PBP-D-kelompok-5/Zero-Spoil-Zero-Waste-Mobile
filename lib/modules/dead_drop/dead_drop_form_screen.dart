import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../widgets/pn/pn_page.dart';
import 'dead_drop_service.dart';
import 'models/food_listing.dart';
import 'models/food_listing_draft.dart';

class DeadDropFormScreen extends StatefulWidget {
  const DeadDropFormScreen({super.key, this.listing});

  final FoodListing? listing;

  @override
  State<DeadDropFormScreen> createState() => _DeadDropFormScreenState();
}

class _DeadDropFormScreenState extends State<DeadDropFormScreen> {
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

  final _formKey = GlobalKey<FormState>();
  late final FoodListingDraft _draft;
  late final TextEditingController _foodName;
  late final TextEditingController _description;
  late final TextEditingController _pickupLocation;
  late final TextEditingController _pickupNotes;
  late final TextEditingController _latitude;
  late final TextEditingController _longitude;

  bool _saving = false;
  bool _geocoding = false;
  String? _geocodeMessage;
  bool _geocodeIsError = false;
  String? _pickupTimeError;
  ApiException? _serverError;

  bool get _isEdit => widget.listing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.listing;
    _draft = existing == null
        ? FoodListingDraft()
        : FoodListingDraft.fromListing(existing);
    _foodName = TextEditingController(text: _draft.foodName);
    _description = TextEditingController(text: _draft.description);
    _pickupLocation = TextEditingController(text: _draft.pickupLocation);
    _pickupNotes = TextEditingController(text: _draft.pickupNotes);
    _latitude = TextEditingController(
      text: _draft.latitude == null ? '' : '${_draft.latitude}',
    );
    _longitude = TextEditingController(
      text: _draft.longitude == null ? '' : '${_draft.longitude}',
    );
  }

  @override
  void dispose() {
    _foodName.dispose();
    _description.dispose();
    _pickupLocation.dispose();
    _pickupNotes.dispose();
    _latitude.dispose();
    _longitude.dispose();
    super.dispose();
  }

  String? _fieldError(String field) => _serverError?.fieldError(field);

  String _formatDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = _months[local.month - 1];
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day $month ${local.year}, $hour:$minute';
  }

  Future<void> _pickPickupTime() async {
    final now = DateTime.now();
    final initial = _draft.pickupTime.isBefore(now) ? now : _draft.pickupTime;
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
      helpText: 'Tanggal penjemputan',
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_draft.pickupTime),
      helpText: 'Waktu penjemputan',
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _draft.pickupTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
      _pickupTimeError = null;
    });
  }

  String? _validateCoordinate(
    String? raw, {
    required String label,
    required double min,
    required double max,
  }) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return '$label wajib diisi.';
    final value = double.tryParse(text);
    if (value == null || !value.isFinite) {
      return '$label harus berupa angka.';
    }
    if (value < min || value > max) {
      return '$label harus antara ${min.toInt()} dan ${max.toInt()}.';
    }
    return null;
  }

  Future<void> _geocodeLocation() async {
    final query = _pickupLocation.text.trim();
    if (query.isEmpty) {
      setState(() {
        _geocodeMessage = 'Masukkan nama atau alamat lokasi dulu.';
        _geocodeIsError = true;
      });
      return;
    }

    setState(() {
      _geocoding = true;
      _geocodeMessage = 'Sedang mencari lokasi…';
      _geocodeIsError = false;
    });

    try {
      final result = await DeadDropService(
        context.read<ApiClient>(),
      ).geocodeLocation(query);
      if (!mounted) return;
      _latitude.text = '${result.latitude}';
      _longitude.text = '${result.longitude}';
      setState(() {
        _geocodeMessage = 'Koordinat ditemukan: ${result.displayName}';
        _geocodeIsError = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _geocodeMessage = error.message;
        _geocodeIsError = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _geocodeMessage = 'Pencarian lokasi gagal.';
        _geocodeIsError = true;
      });
    } finally {
      if (mounted) {
        setState(() => _geocoding = false);
      }
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _serverError = null;
      _pickupTimeError = null;
    });

    final formValid = _formKey.currentState?.validate() ?? false;
    final pickupInFuture = _draft.pickupTime.isAfter(DateTime.now());
    if (!pickupInFuture) {
      setState(() {
        _pickupTimeError = 'Jadwal penjemputan harus di waktu mendatang.';
      });
    }
    if (!formValid || !pickupInFuture) return;

    _draft
      ..foodName = _foodName.text
      ..description = _description.text
      ..pickupLocation = _pickupLocation.text
      ..pickupNotes = _pickupNotes.text
      ..latitude = double.parse(_latitude.text.trim())
      ..longitude = double.parse(_longitude.text.trim());

    final service = DeadDropService(context.read<ApiClient>());
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final existing = widget.listing;

    setState(() => _saving = true);
    try {
      final saved = existing == null
          ? await service.createListing(_draft)
          : await service.updateListing(existing.id, _draft);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            existing == null
                ? '${saved.foodName} berhasil dibagikan di Dead Drop.'
                : '${saved.foodName} berhasil diperbarui.',
          ),
        ),
      );
      navigator.pop(saved);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _serverError = error;
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            error.fieldErrors.isNotEmpty
                ? 'Periksa lagi isian yang ditandai.'
                : error.message,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan listing makanan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pickupError = _pickupTimeError ?? _fieldError('pickup_time');

    return PnScaffold(
      activeModule: 3,
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 28, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            Text(_isEdit ? 'Edit listing' : 'Bagikan Makanan', style: PnType.heading(context)),
            const SizedBox(height: 24),
            TextFormField(
              key: const Key('dd-form-food-name'),
              controller: _foodName,
              maxLength: 100,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Nama makanan',
                hintText: 'mis. Kangkung segar 1 ikat',
                errorText: _fieldError('food_name'),
              ),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? 'Nama makanan wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('dd-form-description'),
              controller: _description,
              minLines: 3,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Kondisi dan deskripsi',
                hintText: 'Jelaskan kondisi bahan makanan atau porsinya',
                errorText: _fieldError('description'),
              ),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? 'Kondisi dan deskripsi wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('dd-form-pickup-location'),
              controller: _pickupLocation,
              maxLength: 255,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Alamat / nama lokasi',
                hintText: 'mis. Asrama UI Depok',
                errorText: _fieldError('pickup_location'),
              ),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? 'Alamat atau nama lokasi wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('dd-form-geocode'),
              onPressed: (_geocoding || _saving) ? null : _geocodeLocation,
              icon: _geocoding
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.location_searching),
              label: const Text('Cari koordinat lokasi'),
            ),
            if (_geocodeMessage != null) ...[
              const SizedBox(height: 6),
              Text(
                _geocodeMessage!,
                key: const Key('dd-form-geocode-message'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: _geocodeIsError
                      ? Theme.of(context).colorScheme.error
                      : null,
                ),
              ),
            ],
            const SizedBox(height: 12),
            InkWell(
              key: const Key('dd-form-pickup-time'),
              onTap: _saving ? null : _pickPickupTime,
              borderRadius: BorderRadius.circular(4),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Jadwal penjemputan',
                  errorText: pickupError,
                  suffixIcon: const Icon(Icons.calendar_today),
                ),
                child: Text(_formatDateTime(_draft.pickupTime)),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('dd-form-pickup-notes'),
              controller: _pickupNotes,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Catatan titik temu/penjemputan',
                hintText: 'mis. Temui saya di depan gerbang kos',
                errorText: _fieldError('pickup_notes'),
              ),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? 'Catatan titik temu wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('dd-form-latitude'),
                    controller: _latitude,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Latitude',
                      hintText: '-6.34835',
                      errorText: _fieldError('latitude'),
                    ),
                    validator: (value) => _validateCoordinate(
                      value,
                      label: 'Latitude',
                      min: -90,
                      max: 90,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    key: const Key('dd-form-longitude'),
                    controller: _longitude,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: 'Longitude',
                      hintText: '106.829771',
                      errorText: _fieldError('longitude'),
                    ),
                    validator: (value) => _validateCoordinate(
                      value,
                      label: 'Longitude',
                      min: -180,
                      max: 180,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('dd-form-submit'),
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isEdit ? 'Simpan perubahan' : 'Publikasikan'),
            ),
          ],
          ),
        ),
      ),
    );
  }
}
