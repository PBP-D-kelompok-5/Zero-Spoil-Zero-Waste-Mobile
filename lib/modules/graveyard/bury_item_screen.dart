import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pn/pn_page.dart';
import '../../widgets/pn/pn_widgets.dart';
import '../death_clock/models/pantry_item.dart';
import 'graveyard_service.dart';
import 'models/graveyard_choices.dart';
import 'models/graveyard_draft.dart';
import 'models/graveyard_item.dart';

/// Formulir konfirmasi pemindahan bahan aktif dari Pantry Death Clock ke The Graveyard
/// (`POST /api/graveyard/move/<pantry_item_id>/`), padanan `move_form.html`.
class BuryItemScreen extends StatefulWidget {
  const BuryItemScreen({super.key, required this.pantryItem});

  final PantryItem pantryItem;

  @override
  State<BuryItemScreen> createState() => _BuryItemScreenState();
}

class _BuryItemScreenState extends State<BuryItemScreen> {
  final _formKey = GlobalKey<FormState>();
  late final GraveyardMoveDraft _draft;
  late final TextEditingController _lossController;
  late final TextEditingController _weightController;
  late final TextEditingController _notesController;

  bool _burying = false;
  ApiException? _serverError;

  @override
  void initState() {
    super.initState();
    _draft = GraveyardMoveDraft(notes: widget.pantryItem.notes);
    _lossController = TextEditingController();
    _weightController = TextEditingController();
    _notesController = TextEditingController(text: widget.pantryItem.notes);
  }

  @override
  void dispose() {
    _lossController.dispose();
    _weightController.dispose();
    _notesController.dispose();
    super.dispose();
  }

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

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _serverError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    _draft
      ..estimatedLoss = _parseOptionalDecimal(_lossController.text) ?? 0.0
      ..weightG = _parseOptionalDecimal(_weightController.text) ?? 0.0
      ..notes = _notesController.text.trim();

    final service = GraveyardService(context.read<ApiClient>());
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    setState(() => _burying = true);
    try {
      final created = await service.moveFromDeathClock(
        widget.pantryItem.id,
        _draft,
      );
      if (!reduceMotion) {
        await Future<void>.delayed(const Duration(milliseconds: 650));
      }
      if (!mounted) return;
      navigator.pop(created);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _burying = false;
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
    final item = widget.pantryItem;

    return Stack(
      children: [
        PnScaffold(
          activeModule: 1,
          body: SafeArea(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 28, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PnHighlightedText(
                      'Kuburkan ${item.name}',
                      highlight: item.name,
                      color: palette.highlight(PnTone.blood),
                      style: PnType.heading(context),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: PnPalette.of(context).card,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: PnPalette.of(context).line, width: 1.5),
                        boxShadow: [BoxShadow(color: PnPalette.of(context).shadow, offset: const Offset(4, 4))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${item.categoryLabel} · ${item.quantityLabel}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.muted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Kedaluwarsa: ${formatGraveyardDate(formatIsoDate(item.expiryDate))}',
                            style: AppTheme.mono(context).copyWith(
                              color: palette.blood,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Bahan ini akan dihapus dari Death Clock dan dicatat ke neraca analitik Graveyard.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      key: const Key('bury-form-reason'),
                      initialValue: _draft.reason,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Alasan pembusukan atau pembuangan',
                        errorText: _fieldError('reason'),
                      ),
                      items: [
                        for (final choice in GraveyardChoices.reasons)
                          DropdownMenuItem<String>(
                            value: choice.code,
                            child: Text(
                              choice.label,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _draft.reason = value);
                      },
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            key: const Key('bury-form-loss'),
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
                              if (parsed == null) return 'Angka tidak valid.';
                              if (parsed < 0) return 'Tidak boleh negatif.';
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
                            key: const Key('bury-form-weight'),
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
                              if (parsed == null) return 'Angka tidak valid.';
                              if (parsed < 0) return 'Tidak boleh negatif.';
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
                    InkWell(
                      key: const Key('bury-form-disposed-at'),
                      onTap: _pickDisposedAt,
                      borderRadius: BorderRadius.circular(4),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Tanggal dibuang',
                          errorText: _fieldError('disposed_at'),
                          suffixIcon: const Icon(
                            Icons.calendar_today_outlined,
                            size: 20,
                          ),
                        ),
                        child: Text(
                          formatGraveyardDate(formatIsoDate(_draft.disposedAt)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('bury-form-notes'),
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
                    FilledButton.icon(
                      key: const Key('bury-form-submit'),
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.blood,
                        foregroundColor: theme.colorScheme.onError,
                      ),
                      onPressed: _burying ? null : _submit,
                      icon: const Icon(Icons.delete_sweep_outlined),
                      label: const Text('Konfirmasi Pemindahan ke Graveyard'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !_burying,
            child: AnimatedOpacity(
              key: const Key('bury-ritual-overlay'),
              opacity: _burying ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 220),
              child: Material(
                color: theme.scaffoldBackgroundColor.withValues(alpha: 0.94),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: AnimatedScale(
                      scale: _burying ? 1.0 : 0.85,
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutBack,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 84,
                            height: 84,
                            decoration: BoxDecoration(
                              color: palette.blood.withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                              border: Border.all(color: palette.blood, width: 2),
                            ),
                            child: Icon(
                              Icons.dangerous_outlined,
                              size: 46,
                              color: palette.blood,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Menguburkan ${item.name}...',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '"Resurrected no more. Istirahatlah dengan tenang di Graveyard."',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: palette.muted,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
