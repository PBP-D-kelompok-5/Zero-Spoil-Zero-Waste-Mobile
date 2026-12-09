import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pn/pn_page.dart';
import 'death_clock_service.dart';
import 'models/dates.dart';
import 'models/pantry_choices.dart';
import 'models/pantry_item.dart';
import 'models/pantry_item_draft.dart';

/// Form tambah bahan (`POST items/`) atau ubah bahan (`PUT items/<id>/`) bila [item] diisi.
/// Aturannya sama dengan form di situs web; error dari server ditampilkan di field masing-masing.
/// Bahan hasil simpan dikembalikan lewat `Navigator.pop`.
class PantryItemFormScreen extends StatefulWidget {
  const PantryItemFormScreen({super.key, this.item});

  final PantryItem? item;

  @override
  State<PantryItemFormScreen> createState() => _PantryItemFormScreenState();
}

class _PantryItemFormScreenState extends State<PantryItemFormScreen> {
  static const _estimateHelp =
      'Dihitung dari kategori dan tempat simpan. Label kemasan tetap jadi acuan utama.';

  final _formKey = GlobalKey<FormState>();
  late final PantryItemDraft _draft;
  late final TextEditingController _name;
  late final TextEditingController _quantity;
  late final TextEditingController _notes;
  bool _saving = false;

  /// Error per field dari server (400), mis. `{"expiry_date": ["..."]}`.
  ApiException? _serverError;

  bool get _isEdit => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _draft = item == null ? PantryItemDraft() : PantryItemDraft.fromItem(item);
    _name = TextEditingController(text: _draft.name);
    _quantity = TextEditingController(text: '${_draft.quantity}');
    _notes = TextEditingController(text: _draft.notes);
  }

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    _notes.dispose();
    super.dispose();
  }

  String? _fieldError(String field) => _serverError?.fieldError(field);

  Future<void> _pickPurchaseDate() async {
    final today = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _draft.purchaseDate.isAfter(today) ? today : _draft.purchaseDate,
      firstDate: DateTime(2000),
      lastDate: today,
      helpText: 'Tanggal beli',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _draft.purchaseDate = picked;
      final expiry = _draft.expiryDate;
      if (expiry != null && expiry.isBefore(picked)) _draft.expiryDate = picked;
    });
  }

  /// Memilih tanggal kedaluwarsa dari label kemasan. Batal memilih = tetap perkiraan otomatis.
  Future<void> _pickExpiryDate() async {
    final purchase = _draft.purchaseDate;
    var initial = _draft.expiryDate ?? widget.item?.expiryDate ?? purchase.add(const Duration(days: 7));
    if (initial.isBefore(purchase)) initial = purchase;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: purchase,
      lastDate: DateTime(purchase.year + 10),
      helpText: 'Tanggal kedaluwarsa',
    );
    if (picked == null || !mounted) return;
    setState(() => _draft.expiryDate = picked);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _serverError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    _draft
      ..name = _name.text
      ..quantity = int.parse(_quantity.text)
      ..notes = _notes.text;
    final service = DeathClockService(context.read<ApiClient>());
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final item = widget.item;

    setState(() => _saving = true);
    try {
      final saved = item == null
          ? await service.createItem(_draft)
          : await service.updateItem(item.id, _draft);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            item == null
                ? '${saved.name} ditambahkan ke inventaris.'
                : 'Perubahan ${saved.name} disimpan.',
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
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            hasFieldErrors ? 'Periksa lagi isian yang ditandai.' : deathClockErrorText(error),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = PnPalette.of(context).muted;
    final expiry = _draft.expiryDate;

    return PnScaffold(
      activeModule: 1,
      body: Form(
        key: _formKey,
        child: PnPageList(
          footer: false,
          children: [
            Text(_isEdit ? 'Ubah bahan' : 'Tambah bahan', style: PnType.heading(context)),
            const SizedBox(height: 8),
            Text(
              'Kosongkan tanggal kedaluwarsa bila belum tahu; Death Clock akan memperkirakannya.',
              style: theme.textTheme.bodySmall?.copyWith(color: muted, fontSize: 14),
            ),
            const SizedBox(height: 24),
            TextFormField(
              key: const Key('dc-form-name'),
              controller: _name,
              maxLength: 100,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Nama bahan',
                hintText: 'mis. Bayam',
                errorText: _fieldError('name'),
              ),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'Nama bahan wajib diisi.' : null,
            ),
            const SizedBox(height: 8),
            _ChoiceField(
              key: const Key('dc-form-category'),
              label: 'Kategori',
              value: _draft.category,
              choices: PantryChoices.categories,
              errorText: _fieldError('category'),
              onChanged: (value) => setState(() => _draft.category = value),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('dc-form-quantity'),
                    controller: _quantity,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Jumlah',
                      errorText: _fieldError('quantity'),
                    ),
                    validator: (value) {
                      final number = int.tryParse(value ?? '');
                      if (number == null ||
                          number < PantryChoices.minQuantity ||
                          number > PantryChoices.maxQuantity) {
                        return 'Isi angka 1-9999.';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ChoiceField(
                    key: const Key('dc-form-unit'),
                    label: 'Satuan',
                    value: _draft.unit,
                    choices: PantryChoices.units,
                    errorText: _fieldError('unit'),
                    onChanged: (value) => setState(() => _draft.unit = value),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _ChoiceField(
              key: const Key('dc-form-storage'),
              label: 'Tempat simpan',
              value: _draft.storage,
              choices: PantryChoices.storages,
              errorText: _fieldError('storage'),
              onChanged: (value) => setState(() => _draft.storage = value),
            ),
            const SizedBox(height: 16),
            _DateField(
              key: const Key('dc-form-purchase-date'),
              label: 'Tanggal beli',
              date: _draft.purchaseDate,
              errorText: _fieldError('purchase_date'),
              onTap: _pickPurchaseDate,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              key: const Key('dc-form-auto-expiry'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Perkirakan kedaluwarsa otomatis'),
              subtitle: Text(
                expiry == null ? _estimateHelp : 'Memakai tanggal dari label kemasan.',
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
              value: expiry == null,
              onChanged: (auto) {
                if (auto) {
                  setState(() => _draft.expiryDate = null);
                } else {
                  _pickExpiryDate();
                }
              },
            ),
            if (expiry != null)
              _DateField(
                key: const Key('dc-form-expiry-date'),
                label: 'Tanggal kedaluwarsa',
                date: expiry,
                errorText: _fieldError('expiry_date'),
                onTap: _pickExpiryDate,
              )
            else if (_fieldError('expiry_date') case final error?)
              Text(error, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('dc-form-notes'),
              controller: _notes,
              maxLength: 200,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: 'Catatan (opsional)',
                hintText: 'mis. sisa setengah ikat, rak paling bawah',
                errorText: _fieldError('notes'),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('dc-form-submit'),
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isEdit ? 'Simpan perubahan' : 'Tambah bahan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceField extends StatelessWidget {
  const _ChoiceField({
    super.key,
    required this.label,
    required this.value,
    required this.choices,
    required this.onChanged,
    this.errorText,
  });

  final String label;
  final String value;
  final List<PantryChoice> choices;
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
          DropdownMenuItem(
            value: choice.code,
            child: Text(choice.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    );
  }
}

/// Field tanggal yang membuka date picker saat diketuk.
class _DateField extends StatelessWidget {
  const _DateField({
    super.key,
    required this.label,
    required this.date,
    required this.onTap,
    this.errorText,
  });

  final String label;
  final DateTime date;
  final VoidCallback onTap;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          errorText: errorText,
          suffixIcon: const Icon(Icons.calendar_today_outlined),
        ),
        child: Text(displayDate(date)),
      ),
    );
  }
}
