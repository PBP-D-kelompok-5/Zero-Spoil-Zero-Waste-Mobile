import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pn/pn_page.dart';
import 'grimoire_detail_screen.dart';
import 'grimoire_form_screen.dart';
import 'models/guide.dart';
import 'widgets/grimoire_guide_card.dart';

/// Modul 5 · Preservation Grimoire & Smell Test, milik Syarif.
class GrimoireScreen extends StatefulWidget {
  const GrimoireScreen({super.key});

  @override
  State<GrimoireScreen> createState() => _GrimoireScreenState();
}

class _GrimoireScreenState extends State<GrimoireScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = '';
  List<Guide> _guides = [];
  bool _isLoading = true;
  String? _error;

  static const Map<String, String> _categories = {
    '': 'Semua',
    'VEG': 'Sayur & Buah',
    'MEAT': 'Daging & Protein',
    'DAIRY': 'Susu',
    'GRAIN': 'Biji-bijian',
    'OTHER': 'Lainnya',
  };

  @override
  void initState() {
    super.initState();
    _fetchGuides();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchGuides() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final api = context.read<ApiClient>();
      final query = <String, String>{};
      final keyword = _searchController.text.trim();
      if (keyword.isNotEmpty) query['q'] = keyword;
      if (_selectedCategory.isNotEmpty) query['category'] = _selectedCategory;

      final data = await api.get(
        '/api/grimoire/guides/',
        query: query.isNotEmpty ? query : null,
      );
      if (!mounted) return;
      final list = (data as List)
          .map((item) => Guide.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
      setState(() {
        _guides = list;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat daftar Preservation Grimoire.';
        _isLoading = false;
      });
    }
  }

  Future<void> _openCreateForm() async {
    final created = await Navigator.of(context).push<Guide>(
      MaterialPageRoute(builder: (_) => const GrimoireFormScreen()),
    );
    if (created != null && mounted) {
      _fetchGuides();
    }
  }

  Future<void> _openGuide(Guide guide) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => GrimoireDetailScreen(guideId: guide.id, initialGuide: guide),
      ),
    );
    if (changed == true && mounted) {
      _fetchGuides();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    return PnScaffold(
      activeModule: 5,
      body: PnPageList(
        onRefresh: _fetchGuides,
        children: [
          PnHero(
            title: 'Grimoire pengawetan & smell test',
            tone: PnTone.frost,
            titleSize: 34,
            lead: 'Panduan komunitas untuk menyimpan bahan lebih lama dan menilai kelayakannya lewat bau, '
                'tekstur, dan tampilan.',
            actions: [
              FilledButton(
                key: const Key('grimoire-create'),
                onPressed: _openCreateForm,
                child: const Text('+ Tulis panduan'),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _fetchGuides(),
                    decoration: InputDecoration(
                      labelText: 'Cari panduan',
                      hintText: 'Cari bahan, judul, atau metode…',
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                _fetchGuides();
                              },
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text('KATEGORI', style: PnType.label(context)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final entry in _categories.entries)
                        ChoiceChip(
                          label: Text(entry.value),
                          selected: _selectedCategory == entry.key,
                          selectedColor: palette.highlight(PnTone.frost),
                          onSelected: (_) {
                            setState(() => _selectedCategory = entry.key);
                            _fetchGuides();
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  OutlinedButton(
                    key: const Key('grimoire-search-submit'),
                    onPressed: _fetchGuides,
                    child: const Text('Cari'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    Text(_error!, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: _fetchGuides,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          else if (_guides.isEmpty)
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Text(
                  'Belum ada panduan Grimoire.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: palette.muted),
                ),
              ),
            )
          else
            for (final guide in _guides)
              GrimoireGuideCard(guide: guide, onTap: () => _openGuide(guide)),
        ],
      ),
    );
  }
}
