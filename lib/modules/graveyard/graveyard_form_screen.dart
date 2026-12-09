import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pn/pn_page.dart';
import 'graveyard_service.dart';
import 'models/graveyard_choices.dart';
import 'models/graveyard_draft.dart';
import 'models/graveyard_item.dart';

/// Formulir tambah (`POST /api/graveyard/items/`) atau ubah (`PUT /api/graveyard/items/<id>/`)
/// catatan bahan pangan yang berakhir di The Graveyard.
class GraveyardFormScreen extends StatefulWidget {
  const GraveyardFormScreen({super.key, this.item});

  final GraveyardItem? item;

  @override
  State<GraveyardFormScreen> createState() => _GraveyardFormScreenState();
}

class _GraveyardFormScreenState extends State<GraveyardFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final GraveyardItemDraft _draft;
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _lossController;
  late final TextEditingController _weightController;
  late final TextEditingController _notesController;

  bool _saving = false;
  ApiException? _serverError;

  bool get _isEdit => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _draft = item == null ? GraveyardItemDraft() : GraveyardItemDraft.fromItem(item);
    if (!GraveyardChoices.categories.any((c) => c.code == _draft.category)) {
      _draft.category = 'OTHER';
    }
    if (!GraveyardChoices.reasons.any((c) => c.code == _draft.reason)) {
      _draft.reason = 'EXPIRED';
    }
    if (!GraveyardChoices.units.any((c) => c.code == _draft.unit)) {
      _draft.unit = 'pcs';
    }

    _nameController = TextEditingController(text: _draft.name);
    _quantityController = TextEditingController(text: '${_draft.quantity}');
    _lossController = TextEditingController(
      text: item != null && _draft.estimatedLoss > 0
          ? _formatPlainNumber(_draft.estimatedLoss)
          : '',
    );
    _weightController = TextEditingController(
      text: item != null && _draft.weightG > 0
          ? _formatPlainNumber(_draft.weightG)
          : '',
    );
    _notesController = TextEditingController(text: _draft.notes);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _lossController.dispose();
    _weightController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  static String _formatPlainNumber(double value) =>
      value == value.roundToDouble() ? '${value.round()}' : '$value';

  double? _parseOptionalDecimal(String? raw) {
    final trimmed = (raw ?? '').trim().replaceAll(',', '.');
    if (trimmed.isEmpty) return 0.0;
    return double.tryParse(trimmed);
  }

  String? _fieldError(String field) => _serverError?.fieldError(field);

  Future<void> _pickDisposedAt() async {
    final today = graveyardDateOnly(DateTime.now());
    final initial = _draft.disposedAt.isAfter(today) ? today : _draft.disposedAt;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: today,
      helpText: 'Tanggal dibuang',
    );
    if (picked == null || !mounted) return;
    setState(() => _draft.disposedAt = graveyardDateOnly(picked));
  }

  Future<void> _pickExpiryDate() async {
    final today = graveyardDateOnly(DateTime.now());
    final initial = _draft.expiryDate ?? _draft.disposedAt;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(today.year + 10),
      helpText: 'Tanggal kedaluwarsa (opsional)',
    );
    if (picked == null || !mounted) return;
    setState(() => _draft.expiryDate = graveyardDateOnly(picked));
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _serverError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    _draft
      ..name = _nameController.text.trim()
      ..quantity = int.parse(_quantityController.text.trim())
      ..estimatedLoss = _parseOptionalDecimal(_lossController.text) ?? 0.0
      ..weightG = _parseOptionalDecimal(_weightController.text) ?? 0.0
      ..notes = _notesController.text.trim();

    final service = GraveyardService(context.read<ApiClient>());
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final existing = widget.item;

    setState(() => _saving = true);
    try {
      final saved = existing == null
          ? await service.createItem(_draft)
          : await service.updateItem(existing.id, _draft);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              existing == null
                  ? 'Catatan "${saved.name}" ditambahkan ke Graveyard.'
                  : 'Catatan "${saved.name}" berhasil diperbarui.',
            ),
          ),
        );
      navigator.pop(saved);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        if (error is ApiException) _serverError = error;
      });
      final hasFieldErrors = error is ApiException && error.fieldErrors.isNotEmpty;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              hasFieldErrors
                  ? 'Periksa lagi isian yang ditandai.'
                  : graveyardErrorText(error),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);

    return PnScaffold(
      activeModule: 4,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 28, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              Text(_isEdit ? 'Ubah Catatan Nisan' : 'Catat Limbah Baru', style: PnType.heading(context)),
              const SizedBox(height: 24),
              TextFormField(
                key: const Key('graveyard-form-name'),
                controller: _nameController,
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Nama bahan makanan',
                  hintText: 'mis. Susu UHT Cokelat',
                  errorText: _fieldError('name'),
                ),
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'Nama bahan makanan wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 8),
              _ChoiceDropdown(
                key: const Key('graveyard-form-category'),
                label: 'Kategori pangan',
                value: _draft.category,
                choices: GraveyardChoices.categories,
                errorText: _fieldError('category'),
                onChanged: (value) => setState(() => _draft.category = value),
              ),
              const SizedBox(height: 16),
              _ChoiceDropdown(
                key: const Key('graveyard-form-reason'),
                label: 'Alasan pembuangan',
                value: _draft.reason,
                choices: GraveyardChoices.reasons,
                errorText: _fieldError('reason'),
                onChanged: (value) => setState(() => _draft.reason = value),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('graveyard-form-quantity'),
                      controller: _quantityController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Jumlah',
                        errorText: _fieldError('quantity'),
                      ),
                      validator: (value) {
                        final parsed = int.tryParse((value ?? '').trim());
                        if (parsed == null ||
                            parsed < GraveyardChoices.minQuantity ||
                            parsed > GraveyardChoices.maxQuantity) {
                          return 'Jumlah bahan minimal 1 (maks. 9999).';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ChoiceDropdown(
                      key: const Key('graveyard-form-unit'),
                      label: 'Satuan',
                      value: _draft.unit,
                      choices: GraveyardChoices.units,
                      errorText: _fieldError('unit'),
                      onChanged: (value) => setState(() => _draft.unit = value),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('graveyard-form-loss'),
                      controller: _lossController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Estimasi kerugian (Rp)',
                        hintText: '0',
                        errorText: _fieldError('estimated_loss'),
                      ),
                      validator: (value) {
                        final parsed = _parseOptionalDecimal(value);
                        if (parsed == null) return 'Masukkan angka yang valid.';
                        if (parsed < 0) return 'Kerugian tidak boleh negatif.';
                        if (parsed > GraveyardChoices.maxEstimatedLoss) {
                          return 'Nominal terlalu besar.';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      key: const Key('graveyard-form-weight'),
                      controller: _weightController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Estimasi berat (g)',
                        hintText: '0 = otomatis',
                        errorText: _fieldError('weight_g'),
                      ),
                      validator: (value) {
                        final parsed = _parseOptionalDecimal(value);
                        if (parsed == null) return 'Masukkan angka yang valid.';
                        if (parsed < 0) return 'Berat tidak boleh negatif.';
                        if (parsed > GraveyardChoices.maxWeightG) {
                          return 'Berat terlalu besar.';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _DatePickerField(
                key: const Key('graveyard-form-disposed-at'),
                label: 'Tanggal dibuang',
                valueText: formatGraveyardDate(formatIsoDate(_draft.disposedAt)),
                errorText: _fieldError('disposed_at'),
                onTap: _pickDisposedAt,
              ),
              const SizedBox(height: 16),
              _DatePickerField(
                key: const Key('graveyard-form-expiry-date'),
                label: 'Tanggal kedaluwarsa (opsional)',
                valueText: _draft.expiryDate == null
                    ? 'Belum diisi'
                    : formatGraveyardDate(formatIsoDate(_draft.expiryDate!)),
                isPlaceholder: _draft.expiryDate == null,
                errorText: _fieldError('expiry_date'),
                onTap: _pickExpiryDate,
                onClear: _draft.expiryDate == null
                    ? null
                    : () => setState(() => _draft.expiryDate = null),
                clearButtonKey: const Key('graveyard-form-expiry-clear'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('graveyard-form-notes'),
                controller: _notesController,
                maxLines: 3,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: 'Catatan tambahan (opsional)',
                  hintText: 'mis. Mengendap di bagian belakang kulkas...',
                  errorText: _fieldError('notes'),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('graveyard-form-submit'),
                style: FilledButton.styleFrom(
                  backgroundColor: palette.blood,
                  foregroundColor: theme.colorScheme.onError,
                ),
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.colorScheme.onError,
                        ),
                      )
                    : Text(_isEdit ? 'Simpan Perubahan' : 'Catat ke Graveyard'),
              ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChoiceDropdown extends StatelessWidget {
  const _ChoiceDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.choices,
    required this.onChanged,
    this.errorText,
  });

  final String label;
  final String value;
  final List<GraveyardChoice> choices;
  final ValueChanged<String> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, errorText: errorText),
      items: [
        for (final choice in choices)
          DropdownMenuItem<String>(
            value: choice.code,
            child: Text(choice.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (selected) {
        if (selected != null) onChanged(selected);
      },
    );
  }
}

class _DatePickerField extends StatelessWidget {
  const _DatePickerField({
    super.key,
    required this.label,
    required this.valueText,
    required this.onTap,
    this.isPlaceholder = false,
    this.errorText,
    this.onClear,
    this.clearButtonKey,
  });

  final String label;
  final String valueText;
  final VoidCallback onTap;
  final bool isPlaceholder;
  final String? errorText;
  final VoidCallback? onClear;
  final Key? clearButtonKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          errorText: errorText,
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onClear != null)
                IconButton(
                  key: clearButtonKey,
                  onPressed: onClear,
                  icon: const Icon(Icons.clear, size: 18),
                  tooltip: 'Hapus tanggal',
                ),
              const Padding(
                padding: EdgeInsets.only(right: 12),
                child: Icon(Icons.calendar_today_outlined, size: 20),
              ),
            ],
          ),
        ),
        child: Text(
          valueText,
          style: isPlaceholder
              ? theme.textTheme.bodyMedium?.copyWith(color: palette.muted)
              : theme.textTheme.bodyMedium,
        ),
      ),
    );
  }
}
