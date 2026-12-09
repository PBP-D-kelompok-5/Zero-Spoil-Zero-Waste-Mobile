import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pn/pn_page.dart';
import 'dead_drop_location_service.dart';
import 'dead_drop_service.dart';
import 'models/food_listing.dart';
import 'models/food_listing_draft.dart';
import 'widgets/dead_drop_ui.dart';

class DeadDropFormScreen extends StatefulWidget {
  const DeadDropFormScreen({
    super.key,
    this.listing,
    this.locationService,
  });

  final FoodListing? listing;
  final DeadDropLocationService? locationService;

  @override
  State<DeadDropFormScreen> createState() => _DeadDropFormScreenState();
}

class _DeadDropFormScreenState extends State<DeadDropFormScreen> {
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
  bool _locating = false;
  String? _geocodeMessage;
  bool _geocodeIsError = false;
  bool _canOpenLocationSettings = false;
  bool _canOpenAppSettings = false;
  String? _pickupTimeError;
  ApiException? _serverError;

  bool get _isEdit => widget.listing != null;
  bool get _locationBusy => _geocoding || _locating;
  DeadDropLocationService get _locationService =>
      widget.locationService ?? const GeolocatorDeadDropLocationService();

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

  InputDecoration _inputDecoration({
    required String labelText,
    String? hintText,
    String? errorText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      errorText: errorText,
      suffixIcon: suffixIcon,
    );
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

  static String _truncateLocation(String value) {
    final trimmed = value.trim();
    return trimmed.length <= 255
        ? trimmed
        : trimmed.substring(0, 255).trimRight();
  }

  Future<void> _useCurrentLocation() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _locating = true;
      _geocodeMessage = 'Mengambil lokasi GPS saat ini…';
      _geocodeIsError = false;
      _canOpenLocationSettings = false;
      _canOpenAppSettings = false;
    });

    try {
      final coords = await _locationService.getCurrentCoordinates();
      if (!mounted) return;
      _latitude.text = '${coords.latitude}';
      _longitude.text = '${coords.longitude}';

      setState(() {
        _geocodeMessage = 'Koordinat GPS ditemukan. Mencari nama alamat…';
        _geocodeIsError = false;
      });

      try {
        final resolved = await DeadDropService(
          context.read<ApiClient>(),
        ).reverseGeocodeLocation(coords.latitude, coords.longitude);
        if (!mounted) return;
        final address = _truncateLocation(resolved.displayName);
        if (address.isNotEmpty) {
          _pickupLocation.text = address;
        }
        setState(() {
          _geocodeMessage = 'Lokasi GPS ditemukan: ${resolved.displayName}';
          _geocodeIsError = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _geocodeMessage =
              'Koordinat GPS berhasil diambil. Alamat otomatis tidak tersedia, silakan isi nama lokasi secara manual.';
          _geocodeIsError = false;
        });
      }
    } on DeadDropLocationException catch (error) {
      if (!mounted) return;
      setState(() {
        _geocodeMessage = error.message;
        _geocodeIsError = true;
        _canOpenLocationSettings = error.canOpenLocationSettings;
        _canOpenAppSettings = error.canOpenSettings;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _geocodeMessage = 'Lokasi saat ini tidak bisa diambil.';
        _geocodeIsError = true;
      });
    } finally {
      if (mounted) {
        setState(() => _locating = false);
      }
    }
  }

  Future<void> _geocodeLocation() async {
    final query = _pickupLocation.text.trim();
    if (query.isEmpty) {
      setState(() {
        _geocodeMessage = 'Masukkan nama atau alamat lokasi dulu.';
        _geocodeIsError = true;
        _canOpenLocationSettings = false;
        _canOpenAppSettings = false;
      });
      return;
    }

    setState(() {
      _geocoding = true;
      _geocodeMessage = 'Sedang mencari lokasi…';
      _geocodeIsError = false;
      _canOpenLocationSettings = false;
      _canOpenAppSettings = false;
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
    final navigator = Navigator.of(context);
    final existing = widget.listing;

    setState(() => _saving = true);
    try {
      final saved = existing == null
          ? await service.createListing(_draft)
          : await service.updateListing(existing.id, _draft);
      if (!mounted) return;
      showDeadDropSnackBar(
        context,
        existing == null
            ? '${saved.foodName} berhasil dibagikan di Dead Drop.'
            : '${saved.foodName} berhasil diperbarui.',
      );
      navigator.pop(saved);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _serverError = error;
      });
      showDeadDropSnackBar(
        context,
        error.fieldErrors.isNotEmpty
            ? 'Periksa lagi isian yang ditandai.'
            : error.message,
        tone: DeadDropSnackTone.error,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showDeadDropSnackBar(
        context,
        'Gagal menyimpan listing makanan.',
        tone: DeadDropSnackTone.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final pickupError = _pickupTimeError ?? _fieldError('pickup_time');
    final geocodeTone = _geocodeIsError ? palette.blood : palette.frost;

    return PnScaffold(
      activeModule: 3,
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEdit ? 'Edit listing' : 'Bagikan Makanan',
                style: PnType.heading(context),
              ),
              const SizedBox(height: 16),
              // Section 1: Informasi Makanan
              _FormSectionCard(
                title: '1. INFORMASI MAKANAN',
                headerColor: palette.ecto,
                children: [
                  TextFormField(
                    key: const Key('dd-form-food-name'),
                    controller: _foodName,
                    maxLength: 100,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: _inputDecoration(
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
                    decoration: _inputDecoration(
                      labelText: 'Kondisi dan deskripsi',
                      hintText: 'Jelaskan kondisi bahan makanan atau porsinya',
                      errorText: _fieldError('description'),
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Kondisi dan deskripsi wajib diisi.'
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Section 2: Lokasi & Koordinat
              _FormSectionCard(
                title: '2. LOKASI & KOORDINAT',
                headerColor: palette.frost,
                children: [
                  TextFormField(
                    key: const Key('dd-form-pickup-location'),
                    controller: _pickupLocation,
                    maxLength: 255,
                    textInputAction: TextInputAction.next,
                    decoration: _inputDecoration(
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
                    key: const Key('dd-form-gps'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.ecto,
                      side: BorderSide(color: palette.ecto, width: 1.5),
                      backgroundColor: palette.ecto.withValues(alpha: 0.08),
                    ),
                    onPressed: (_locationBusy || _saving)
                        ? null
                        : _useCurrentLocation,
                    icon: _locating
                        ? SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: palette.ecto,
                            ),
                          )
                        : const Icon(Icons.my_location),
                    label: const Text('Gunakan lokasi saat ini'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('dd-form-geocode'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.frost,
                      side: BorderSide(color: palette.frost, width: 1.5),
                      backgroundColor: palette.frost.withValues(alpha: 0.08),
                    ),
                    onPressed: (_locationBusy || _saving)
                        ? null
                        : _geocodeLocation,
                    icon: _geocoding
                        ? SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: palette.frost,
                            ),
                          )
                        : const Icon(Icons.location_searching),
                    label: const Text('Cari koordinat lokasi'),
                  ),
                  if (_geocodeMessage != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: geocodeTone.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: geocodeTone.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _geocodeMessage!,
                            key: const Key('dd-form-geocode-message'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: geocodeTone,
                            ),
                          ),
                          if (_canOpenLocationSettings || _canOpenAppSettings)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                key: const Key('dd-form-gps-settings'),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.only(top: 4),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  foregroundColor: geocodeTone,
                                ),
                                onPressed: _canOpenLocationSettings
                                    ? _locationService.openLocationSettings
                                    : _locationService.openAppSettings,
                                child: Text(
                                  _canOpenLocationSettings
                                      ? 'Buka pengaturan GPS'
                                      : 'Buka pengaturan aplikasi',
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          key: const Key('dd-form-latitude'),
                          controller: _latitude,
                          style: AppTheme.mono(context),
                          keyboardType: const TextInputType.numberWithOptions(
                            signed: true,
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.next,
                          decoration: _inputDecoration(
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
                          style: AppTheme.mono(context),
                          keyboardType: const TextInputType.numberWithOptions(
                            signed: true,
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.done,
                          decoration: _inputDecoration(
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
                ],
              ),
              const SizedBox(height: 14),
              // Section 3: Jadwal & Titik Temu
              _FormSectionCard(
                title: '3. JADWAL & TITIK TEMU',
                headerColor: palette.ember,
                children: [
                  InkWell(
                    key: const Key('dd-form-pickup-time'),
                    onTap: _saving ? null : _pickPickupTime,
                    borderRadius: BorderRadius.circular(6),
                    child: InputDecorator(
                      decoration: _inputDecoration(
                        labelText: 'Jadwal penjemputan',
                        errorText: pickupError,
                        suffixIcon: Icon(
                          Icons.calendar_today,
                          color: palette.frost,
                          size: 18,
                        ),
                      ),
                      child: Text(formatDeadDropDateTime(_draft.pickupTime)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const Key('dd-form-pickup-notes'),
                    controller: _pickupNotes,
                    minLines: 2,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: _inputDecoration(
                      labelText: 'Catatan titik temu/penjemputan',
                      hintText: 'mis. Temui saya di depan gerbang kos',
                      errorText: _fieldError('pickup_notes'),
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Catatan titik temu wajib diisi.'
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('dd-form-cancel'),
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).maybePop(),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      key: const Key('dd-form-submit'),
                      onPressed: _saving ? null : _submit,
                      child: _saving
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_isEdit ? 'Simpan perubahan' : 'Publikasikan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FormSectionCard extends StatelessWidget {
  const _FormSectionCard({
    required this.title,
    required this.headerColor,
    required this.children,
  });

  final String title;
  final Color headerColor;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: theme.textTheme.labelSmall?.copyWith(
                color: headerColor,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
              ),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}
