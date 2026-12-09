import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../widgets/pn/pn_page.dart';
import 'models/recipe.dart';
import 'models/recipe_choices.dart';
import 'models/recipe_draft.dart';
import 'recipe_alchemist_service.dart';

/// Form tulis resep (`POST recipes/`) atau ubah resep (`PUT recipes/<id>/`) bila [recipe]
/// diisi. Aturannya sama dengan `RecipeForm` di Django; error dari server ditampilkan di
/// field masing-masing lewat `ApiException.fieldError`. Resep hasil simpan dikembalikan
/// lewat `Navigator.pop`.
class RecipeFormScreen extends StatefulWidget {
  const RecipeFormScreen({super.key, this.recipe});

  final Recipe? recipe;

  @override
  State<RecipeFormScreen> createState() => _RecipeFormScreenState();
}

class _RecipeFormScreenState extends State<RecipeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final RecipeDraft _draft;
  late final TextEditingController _title;
  late final TextEditingController _ingredients;
  late final TextEditingController _instructions;
  late final TextEditingController _cookTime;
  late final TextEditingController _notes;
  bool _saving = false;

  /// Error per field dari server (400), mis. `{"title": ["..."]}`.
  ApiException? _serverError;

  bool get _isEdit => widget.recipe != null;

  @override
  void initState() {
    super.initState();
    final recipe = widget.recipe;
    _draft = recipe == null ? RecipeDraft() : RecipeDraft.fromRecipe(recipe);
    _title = TextEditingController(text: _draft.title);
    _ingredients = TextEditingController(text: _draft.ingredients);
    _instructions = TextEditingController(text: _draft.instructions);
    _cookTime = TextEditingController(text: '${_draft.cookTimeMinutes ?? ''}');
    _notes = TextEditingController(text: _draft.notes);
  }

  @override
  void dispose() {
    _title.dispose();
    _ingredients.dispose();
    _instructions.dispose();
    _cookTime.dispose();
    _notes.dispose();
    super.dispose();
  }

  String? _fieldError(String field) => _serverError?.fieldError(field);

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _serverError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    _draft
      ..title = _title.text
      ..ingredients = _ingredients.text
      ..instructions = _instructions.text
      ..cookTimeMinutes = int.tryParse(_cookTime.text.trim())
      ..notes = _notes.text;
    final service = RecipeAlchemistService(context.read<ApiClient>());
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final recipe = widget.recipe;

    setState(() => _saving = true);
    try {
      final saved = recipe == null
          ? await service.createRecipe(_draft)
          : await service.updateRecipe(recipe.id, _draft);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            recipe == null
                ? '${saved.title} ditambahkan ke koleksi.'
                : 'Perubahan ${saved.title} disimpan.',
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
            hasFieldErrors
                ? 'Periksa lagi isian yang ditandai.'
                : recipeAlchemistErrorText(error),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PnScaffold(
      activeModule: 2,
      body: Form(
        key: _formKey,
        child: PnPageList(
          footer: false,
          children: [
            Text(_isEdit ? 'Ubah resep' : 'Tulis resep', style: PnType.heading(context)),
            const SizedBox(height: 24),
            TextFormField(
              key: const Key('recipe-form-title'),
              controller: _title,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Judul resep',
                hintText: 'mis. Nasi goreng sisa sayur',
                errorText: _fieldError('title'),
              ),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'Judul resep wajib diisi.' : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('recipe-form-ingredients'),
              controller: _ingredients,
              keyboardType: TextInputType.multiline,
              minLines: 4,
              maxLines: 10,
              decoration: InputDecoration(
                labelText: 'Bahan',
                hintText: '2 butir telur\n1 piring nasi\nbayam',
                helperText: 'Satu bahan per baris.',
                alignLabelWithHint: true,
                errorText: _fieldError('ingredients'),
              ),
              validator: (value) => Recipe.splitLines(value ?? '').isEmpty
                  ? 'Isi minimal satu bahan.'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('recipe-form-instructions'),
              controller: _instructions,
              keyboardType: TextInputType.multiline,
              minLines: 4,
              maxLines: 12,
              decoration: InputDecoration(
                labelText: 'Langkah memasak (opsional)',
                helperText: 'Satu langkah per baris.',
                alignLabelWithHint: true,
                errorText: _fieldError('instructions'),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('recipe-form-time'),
                    controller: _cookTime,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Waktu masak (menit)',
                      errorText: _fieldError('cook_time_minutes'),
                    ),
                    validator: (value) {
                      final text = (value ?? '').trim();
                      if (text.isEmpty) return null; // opsional
                      final minutes = int.tryParse(text);
                      if (minutes == null ||
                          minutes < RecipeDraft.minCookMinutes ||
                          minutes > RecipeDraft.maxCookMinutes) {
                        return 'Isi angka ${RecipeDraft.minCookMinutes}-${RecipeDraft.maxCookMinutes}.';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<RecipeDiet?>(
                    key: const Key('recipe-form-diet'),
                    initialValue: _draft.diet,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Preferensi diet',
                      errorText: _fieldError('diet'),
                    ),
                    items: [
                      const DropdownMenuItem<RecipeDiet?>(
                        value: null,
                        child: Text('Tidak ada'),
                      ),
                      for (final diet in RecipeDiet.values)
                        DropdownMenuItem<RecipeDiet?>(
                          value: diet,
                          child: Text(diet.label, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (value) => setState(() => _draft.diet = value),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('recipe-form-notes'),
              controller: _notes,
              keyboardType: TextInputType.multiline,
              minLines: 2,
              maxLines: 6,
              decoration: InputDecoration(
                labelText: 'Catatan pribadi (opsional)',
                helperText: 'Hanya terlihat olehmu, mis. modifikasi atau pengganti bahan.',
                helperMaxLines: 2,
                alignLabelWithHint: true,
                errorText: _fieldError('notes'),
              ),
            ),
            SwitchListTile(
              key: const Key('recipe-form-public'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Bagikan ke komunitas'),
              subtitle: const Text('Resep terlihat oleh semua orang, termasuk tamu.'),
              value: _draft.isPublic,
              onChanged: (value) => setState(() => _draft.isPublic = value),
            ),
            if (_fieldError('is_public') case final error?)
              Text(
                error,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('recipe-form-submit'),
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isEdit ? 'Simpan perubahan' : 'Simpan resep'),
            ),
          ],
        ),
      ),
    );
  }
}