import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pn/pn_page.dart';
import '../../widgets/pn/pn_widgets.dart';
import 'grimoire_form_screen.dart';
import 'models/guide.dart';

class GrimoireDetailScreen extends StatefulWidget {
  final int guideId;
  final Guide? initialGuide;

  const GrimoireDetailScreen({
    super.key,
    required this.guideId,
    this.initialGuide,
  });

  @override
  State<GrimoireDetailScreen> createState() => _GrimoireDetailScreenState();
}

class _GrimoireDetailScreenState extends State<GrimoireDetailScreen> {
  Guide? _guide;
  bool _isLoading = true;
  bool _isUpvoting = false;
  bool _hasChanged = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _guide = widget.initialGuide;
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final api = context.read<ApiClient>();
      final data = await api.get('/api/grimoire/guides/${widget.guideId}/');
      if (!mounted) return;
      setState(() {
        _guide = Guide.fromJson(Map<String, dynamic>.from(data as Map));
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
        _error = 'Gagal memuat detail panduan.';
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleUpvote() async {
    if (_guide == null || _isUpvoting) return;
    setState(() => _isUpvoting = true);

    try {
      final api = context.read<ApiClient>();
      final data = await api.post(
        '/api/grimoire/guides/${widget.guideId}/upvote/',
        const <String, dynamic>{},
      );
      if (!mounted) return;
      final res = Map<String, dynamic>.from(data as Map);
      setState(() {
        _guide = _guide!.copyWith(
          isUpvoted: res['is_upvoted'] == true,
          totalUpvotes:
              (res['total_upvotes'] as num?)?.toInt() ?? _guide!.totalUpvotes,
        );
        _hasChanged = true;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Login diperlukan untuk memberi upvote.')),
      );
    } finally {
      if (mounted) setState(() => _isUpvoting = false);
    }
  }

  Future<void> _editGuide() async {
    if (_guide == null) return;
    final updated = await Navigator.of(context).push<Guide>(
      MaterialPageRoute(
        builder: (_) => GrimoireFormScreen(existingGuide: _guide),
      ),
    );
    if (updated != null && mounted) {
      setState(() {
        _guide = updated;
        _hasChanged = true;
      });
    }
  }

  Future<void> _deleteGuide() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Panduan'),
        content: const Text('Yakin ingin menghapus panduan Grimoire ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;
    try {
      final api = context.read<ApiClient>();
      await api.delete('/api/grimoire/guides/${widget.guideId}/');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Panduan berhasil dihapus.')),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menghapus panduan (pastikan Anda adalah penulisnya).'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final guide = _guide;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(_hasChanged);
      },
      child: PnScaffold(
        activeModule: 5,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 10, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text('PRESERVATION GRIMOIRE', style: PnType.label(context, color: palette.frost, size: 12)),
                  ),
                  if (guide != null) ...[
                    Tooltip(
                      message: 'Edit Panduan',
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                        onPressed: _editGuide,
                        child: const Text('Edit'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Tooltip(
                      message: 'Hapus Panduan',
                      child: TextButton(
                        style: TextButton.styleFrom(foregroundColor: palette.blood),
                        onPressed: _deleteGuide,
                        child: const Text('Hapus'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: _isLoading && guide == null
            ? const Center(child: CircularProgressIndicator())
            : _error != null && guide == null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _fetchDetail,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _fetchDetail,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            if (guide!.categoryLabel.isNotEmpty)
                              PnBadge(label: guide.categoryLabel, color: palette.frost, uppercase: false),
                            if (guide.preservationMethod.isNotEmpty)
                              PnBadge(label: guide.preservationMethod, color: palette.ecto, uppercase: false),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          guide.title,
                          style: PnType.heading(context, size: 32),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                'Oleh @${guide.author}',
                                style: AppTheme.mono(context).copyWith(fontSize: 11, color: palette.muted),
                              ),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: _isUpvoting ? null : _toggleUpvote,
                              icon: Icon(
                                guide.isUpvoted
                                    ? Icons.thumb_up
                                    : Icons.thumb_up_outlined,
                                size: 18,
                              ),
                              label: Text('Upvote (${guide.totalUpvotes})'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const PnDoubleRule(),
                        const SizedBox(height: 18),
                        _InfoSection(
                          title: 'Panduan Pengawetan',
                          content: guide.content,
                          accent: palette.ecto,
                        ),
                        _InfoSection(
                          title: 'Indikator Bau (Smell Test)',
                          content: guide.smellIndicator,
                          accent: palette.ember,
                        ),
                        _InfoSection(
                          title: 'Indikator Tekstur',
                          content: guide.textureIndicator,
                          accent: palette.frost,
                        ),
                        _InfoSection(
                          title: 'Indikator Visual',
                          content: guide.visualIndicator,
                          accent: palette.blood,
                        ),
                      ],
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoSection extends StatelessWidget {
  final String title;
  final String content;
  final Color accent;

  const _InfoSection({
    required this.title,
    required this.content,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    if (content.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: PnNote(title: title, color: accent, content: content),
    );
  }
}
