import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import 'models/guide.dart';

class GrimoireFormScreen extends StatefulWidget {
  final Guide? existingGuide;

  const GrimoireFormScreen({super.key, this.existingGuide});

  @override
  State<GrimoireFormScreen> createState() => _GrimoireFormScreenState();
}

class _GrimoireFormScreenState extends State<GrimoireFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _methodController;
  late final TextEditingController _contentController;
  late final TextEditingController _smellController;
  late final TextEditingController _textureController;
  late final TextEditingController _visualController;

  late String _selectedCategory;
  bool _isSubmitting = false;

  static const Map<String, String> _categoryChoices = {
    'VEG': 'Sayur & Buah',
    'MEAT': 'Daging & Protein',
    'DAIRY': 'Produk Olahan Susu',
    'GRAIN': 'Biji-bijian & Makanan Kering',
    'OTHER': 'Lainnya',
  };

  bool get _isEdit => widget.existingGuide != null;

  @override
  void initState() {
    super.initState();
    final g = widget.existingGuide;
    _titleController = TextEditingController(text: g?.title ?? '');
    _methodController = TextEditingController(text: g?.preservationMethod ?? '');
    _contentController = TextEditingController(text: g?.content ?? '');
    _smellController = TextEditingController(text: g?.smellIndicator ?? '');
    _textureController = TextEditingController(text: g?.textureIndicator ?? '');
    _visualController = TextEditingController(text: g?.visualIndicator ?? '');
    _selectedCategory =
        (g != null && _categoryChoices.containsKey(g.category))
            ? g.category
            : 'VEG';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _methodController.dispose();
    _contentController.dispose();
    _smellController.dispose();
    _textureController.dispose();
    _visualController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final payload = {
      'title': _titleController.text.trim(),
      'category': _selectedCategory,
      'preservation_method': _methodController.text.trim(),
      'content': _contentController.text.trim(),
      'smell_indicator': _smellController.text.trim(),
      'texture_indicator': _textureController.text.trim(),
      'visual_indicator': _visualController.text.trim(),
    };

    try {
      final api = context.read<ApiClient>();
      final dynamic data;
      if (_isEdit) {
        data = await api.put(
          '/api/grimoire/guides/${widget.existingGuide!.id}/',
          payload,
        );
      } else {
        data = await api.post('/api/grimoire/guides/', payload);
      }

      if (!mounted) return;
      final savedGuide = Guide.fromJson(Map<String, dynamic>.from(data as Map));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? 'Panduan berhasil diperbarui!'
                : 'Panduan Grimoire berhasil ditambahkan!',
          ),
        ),
      );
      Navigator.of(context).pop(savedGuide);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Terjadi kesalahan saat menyimpan panduan.')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Panduan Grimoire' : 'Tambah Panduan Grimoire'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Judul Panduan',
                hintText: 'Contoh: Menyimpan Daun Bawang Agar Tetap Segar',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Judul wajib diisi' : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Kategori Bahan',
                border: OutlineInputBorder(),
              ),
              items: _categoryChoices.entries
                  .map(
                    (e) => DropdownMenuItem(
                      value: e.key,
                      child: Text(e.value, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedCategory = val);
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _methodController,
              decoration: const InputDecoration(
                labelText: 'Metode Pengawetan',
                hintText: 'Contoh: Freezing, Pickling, Vacuum Seal',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Metode pengawetan wajib diisi'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _contentController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Langkah-Langkah Pengawetan',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Langkah pengawetan wajib diisi'
                  : null,
            ),
            const SizedBox(height: 18),
            Text(
              'Indikator Uji Sensori (Smell Test)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _smellController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Indikator Bau (Smell Test)',
                hintText: 'Ciri aroma segar vs mulai membusuk',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Indikator bau wajib diisi'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _textureController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Indikator Tekstur',
                hintText: 'Perubahan tekstur (misal: berlendir, lembek)',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Indikator tekstur wajib diisi'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _visualController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Indikator Visual',
                hintText: 'Perubahan warna atau muncul jamur',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Indikator visual wajib diisi'
                  : null,
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: _isSubmitting ? null : _submit,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_isEdit ? 'Simpan Perubahan' : 'Publikasikan Panduan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}