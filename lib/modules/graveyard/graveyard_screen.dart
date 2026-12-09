import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pn/pn_page.dart';
import '../../widgets/pn/pn_widgets.dart';
import '../../widgets/login_required.dart';
import '../death_clock/death_clock_screen.dart';
import 'graveyard_controller.dart';
import 'graveyard_detail_screen.dart';
import 'graveyard_form_screen.dart';
import 'graveyard_service.dart';
import 'models/graveyard_choices.dart';
import 'models/graveyard_item.dart';
import 'widgets/graveyard_item_card.dart';
import 'widgets/graveyard_summary_card.dart';
import 'widgets/haunting_wrapped_carousel.dart';
import 'widgets/reaper_delete_dialog.dart';

/// Modul 4 · The Graveyard & Waste Analytics, milik Adam.
///
/// Menampilkan riwayat bahan makanan yang terbuang milik pengguna dari
/// `/api/graveyard/`, ringkasan kerugian finansial serta jejak karbon,
/// pencarian & filter kategori, serta operasi CRUD penuh melalui [GraveyardController].
class GraveyardScreen extends StatelessWidget {
  const GraveyardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.watch<ApiClient>();
    if (!api.isLoggedIn) {
      return const PnScaffold(
        activeModule: 4,
        body: LoginRequired(
          title: 'Setiap bahan yang terbuang meninggalkan jejak.',
          highlight: 'meninggalkan jejak.',
          tone: PnTone.blood,
          message: 'Graveyard mencatat bahan yang gagal diselamatkan, lalu menghitung kerugian uang dan estimasi '
              'emisi CO₂-nya. Data riwayat limbah bersifat pribadi. Masuk dulu untuk melihatnya.',
          aside: _GuestBenefits(),
        ),
      );
    }

    return ChangeNotifierProvider<GraveyardController>(
      create: (_) =>
          GraveyardController(GraveyardService(api))..loadAll(),
      child: const _GraveyardView(),
    );
  }
}

class _GraveyardView extends StatefulWidget {
  const _GraveyardView();

  @override
  State<_GraveyardView> createState() => _GraveyardViewState();
}

class _GraveyardViewState extends State<_GraveyardView> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCreateForm(GraveyardController controller) async {
    final created = await Navigator.of(context).push<GraveyardItem>(
      MaterialPageRoute<GraveyardItem>(
        builder: (_) => const GraveyardFormScreen(),
      ),
    );
    if (created != null && mounted) {
      controller.applyCreatedItem(created);
    }
  }

  Future<void> _openEditForm(
    GraveyardController controller,
    GraveyardItem item,
  ) async {
    final updated = await Navigator.of(context).push<GraveyardItem>(
      MaterialPageRoute<GraveyardItem>(
        builder: (_) => GraveyardFormScreen(item: item),
      ),
    );
    if (updated != null && mounted) {
      controller.applyUpdatedItem(updated);
    }
  }

  Future<void> _confirmAndDelete(
    GraveyardController controller,
    GraveyardItem item,
  ) async {
    final confirmed = await showReaperDeleteDialog(
      context,
      itemName: item.name,
    );
    if (!confirmed || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await controller.deleteItemOptimistic(item);
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Arwah "${item.name}" telah dilenyapkan dari Graveyard.',
            ),
          ),
        );
    } catch (error) {
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(graveyardErrorText(error))),
        );
    }
  }

  Future<void> _confirmAndBatchDelete(GraveyardController controller) async {
    final selected = controller.items
        .where((item) => controller.isSelected(item.id))
        .toList();
    if (selected.isEmpty) return;

    final confirmed = await showReaperDeleteDialog(
      context,
      itemName: '${selected.length} catatan',
      itemCount: selected.length,
      previewNames: selected.map((item) => item.name).toList(),
    );
    if (!confirmed || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final result = await controller.deleteSelectedOptimistic();
    if (!mounted) return;

    final String message;
    if (result.allSucceeded) {
      message = '${result.deletedCount} catatan berhasil dilenyapkan dari Graveyard.';
    } else if (result.deletedCount > 0) {
      message =
          '${result.deletedCount} catatan dihapus, ${result.failedCount} gagal: ${result.errorMessage ?? "kesalahan jaringan"}';
    } else {
      message =
          'Gagal menghapus ${result.failedCount} catatan: ${result.errorMessage ?? "coba lagi."}';
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _resetFilters(GraveyardController controller) {
    _searchDebounce?.cancel();
    _searchController.clear();
    controller.resetFilters();
  }

  Future<void> _showAdvancedFilterSheet(
    BuildContext context,
    GraveyardController controller,
  ) async {
    var draftReason = controller.selectedReason;
    var draftFrom = controller.dateFrom;
    var draftTo = controller.dateTo;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            final today = graveyardDateOnly(DateTime.now());
            final theme = Theme.of(modalContext);
            final palette = PnPalette.of(modalContext);

            Future<void> pickFrom() async {
              final picked = await showDatePicker(
                context: modalContext,
                initialDate: draftFrom ?? today,
                firstDate: DateTime(2000),
                lastDate: today,
                helpText: 'Dibuang sejak',
              );
              if (picked != null) {
                setModalState(() => draftFrom = graveyardDateOnly(picked));
              }
            }

            Future<void> pickTo() async {
              final picked = await showDatePicker(
                context: modalContext,
                initialDate: draftTo ?? today,
                firstDate: DateTime(2000),
                lastDate: today,
                helpText: 'Sampai tanggal',
              );
              if (picked != null) {
                setModalState(() => draftTo = graveyardDateOnly(picked));
              }
            }

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  16 + MediaQuery.viewInsetsOf(modalContext).bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Filter Lanjutan',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      key: const Key('graveyard-filter-reason'),
                      initialValue: draftReason,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Alasan pembuangan',
                      ),
                      items: [
                        const DropdownMenuItem<String>(
                          value: '',
                          child: Text('Semua Alasan'),
                        ),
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
                        if (value != null) {
                          setModalState(() => draftReason = value);
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            key: const Key('graveyard-filter-date-from'),
                            onTap: pickFrom,
                            borderRadius: BorderRadius.circular(4),
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Dibuang sejak',
                                suffixIcon: draftFrom == null
                                    ? const Icon(
                                        Icons.calendar_today_outlined,
                                        size: 18,
                                      )
                                    : IconButton(
                                        onPressed: () =>
                                            setModalState(() => draftFrom = null),
                                        icon: const Icon(Icons.clear, size: 18),
                                      ),
                              ),
                              child: Text(
                                draftFrom == null
                                    ? 'Semua'
                                    : formatGraveyardDate(
                                        formatIsoDate(draftFrom!),
                                      ),
                                style: draftFrom == null
                                    ? theme.textTheme.bodyMedium
                                        ?.copyWith(color: palette.muted)
                                    : theme.textTheme.bodyMedium,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            key: const Key('graveyard-filter-date-to'),
                            onTap: pickTo,
                            borderRadius: BorderRadius.circular(4),
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Sampai',
                                suffixIcon: draftTo == null
                                    ? const Icon(
                                        Icons.calendar_today_outlined,
                                        size: 18,
                                      )
                                    : IconButton(
                                        onPressed: () =>
                                            setModalState(() => draftTo = null),
                                        icon: const Icon(Icons.clear, size: 18),
                                      ),
                              ),
                              child: Text(
                                draftTo == null
                                    ? 'Semua'
                                    : formatGraveyardDate(
                                        formatIsoDate(draftTo!),
                                      ),
                                style: draftTo == null
                                    ? theme.textTheme.bodyMedium
                                        ?.copyWith(color: palette.muted)
                                    : theme.textTheme.bodyMedium,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            key: const Key('graveyard-filter-sheet-reset'),
                            onPressed: () {
                              controller.applyAdvancedFilters(
                                reason: '',
                                dateFrom: null,
                                dateTo: null,
                              );
                              Navigator.of(modalContext).pop();
                            },
                            child: const Text('Reset'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            key: const Key('graveyard-filter-sheet-apply'),
                            style: FilledButton.styleFrom(
                              backgroundColor: palette.blood,
                              foregroundColor: theme.colorScheme.onError,
                            ),
                            onPressed: () {
                              controller.applyAdvancedFilters(
                                reason: draftReason,
                                dateFrom: draftFrom,
                                dateTo: draftTo,
                              );
                              Navigator.of(modalContext).pop();
                            },
                            child: const Text('Terapkan'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<GraveyardController>();
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final items = controller.items;

    return PnScaffold(
      activeModule: 4,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 600;
          return PnPageList(
            onRefresh: controller.loadAll,
            children: [
              PnHero(
                title: 'Monumen bahan pangan yang gagal diselamatkan.',
                highlight: 'gagal diselamatkan.',
                tone: PnTone.blood,
                lead: 'Catatan memorial bahan makanan yang berakhir di tempat sampah serta neraca analitik kerugian '
                    'finansial dan jejak emisi karbon pribadi.',
                actions: [
                  OutlinedButton(
                    key: const Key('graveyard-back-death-clock'),
                    onPressed: () => _openDeathClock(context),
                    child: const Text('← Kembali ke Death Clock'),
                  ),
                  FilledButton(
                    key: const Key('graveyard-add-fab'),
                    onPressed: () => _openCreateForm(controller),
                    child: const Text('+ Catat Limbah Baru'),
                  ),
                  Tooltip(
                    message: 'Muat ulang',
                    child: OutlinedButton.icon(
                      onPressed: controller.loading ? null : controller.loadAll,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Segarkan data'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              if (controller.loading) ...[
                LinearProgressIndicator(color: palette.blood),
                const SizedBox(height: 16),
              ],
              if (controller.isOfflineCache) ...[
                PnAlert(
                  key: const Key('graveyard-offline-banner'),
                  tone: PnTone.ember,
                  title: 'Menampilkan data tersimpan sementara (offline).',
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: controller.loadAll,
                      child: const Text('Coba lagi'),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ] else if (controller.error != null && items.isNotEmpty) ...[
                PnAlert(tone: PnTone.blood, message: controller.error!),
                const SizedBox(height: 20),
              ],
              if (controller.loading && items.isEmpty && controller.analytics == null)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (controller.error != null && items.isEmpty && !controller.hasActiveFilter)
                _ErrorCard(message: controller.error!, onRetry: controller.loadAll)
              else ...[
                GraveyardSummaryCard(
                  items: items,
                  analytics: controller.analytics,
                  isWide: isWide,
                ),
                if (controller.wrappedSlides.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  HauntingWrappedCarousel(slides: controller.wrappedSlides),
                ],
                const SizedBox(height: 24),
                _buildFilterCard(context, controller, theme, palette),
                const SizedBox(height: 28),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        'Batu Nisan Pangan (${items.length})',
                        style: PnType.heading(context, size: 24),
                      ),
                    ),
                    if (items.isNotEmpty && !controller.selectionMode)
                      TextButton.icon(
                        key: const Key('graveyard-select-mode-btn'),
                        onPressed: controller.batchDeleting
                            ? null
                            : () => controller.enterSelectionMode(),
                        icon: const Icon(Icons.checklist_outlined, size: 18),
                        label: const Text('Pilih'),
                      ),
                    if (controller.hasActiveFilter && !controller.selectionMode)
                      TextButton(
                        key: const Key('graveyard-reset-filter'),
                        onPressed: () => _resetFilters(controller),
                        child: const Text('Reset'),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Divider(height: 1, color: palette.line.withValues(alpha: 0.6)),
                if (controller.selectionMode) ...[
                  const SizedBox(height: 12),
                  _BatchSelectionBar(
                    controller: controller,
                    theme: theme,
                    palette: palette,
                    onDeleteSelected: () => _confirmAndBatchDelete(controller),
                  ),
                ],
                const SizedBox(height: 16),
                if (items.isEmpty)
                  _buildEmpty(context, controller, theme, palette)
                else if (isWide)
                  Column(
                    key: const Key('graveyard-tablet-grid'),
                    children: [
                      for (var i = 0; i < items.length; i += 2)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _buildItemCard(controller, items[i])),
                            const SizedBox(width: 12),
                            Expanded(
                              child: i + 1 < items.length
                                  ? _buildItemCard(controller, items[i + 1])
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                    ],
                  )
                else
                  for (final item in items) _buildItemCard(controller, item),
              ],
            ],
          );
        },
      ),
    );
  }

  void _openDeathClock(BuildContext context) {
    final navigator = Navigator.of(context);
    navigator.popUntil((route) => route.isFirst);
    navigator.push(MaterialPageRoute<void>(builder: (_) => const DeathClockScreen()));
  }

  /// Panel filter seperti situs: cari, kategori, lalu filter lanjutan
  /// (alasan dan rentang tanggal) di lembar bawah.
  Widget _buildFilterCard(
    BuildContext context,
    GraveyardController controller,
    ThemeData theme,
    PnPalette palette,
  ) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('graveyard-search'),
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (value) {
                _searchDebounce?.cancel();
                controller.setSearchQuery(value);
              },
              onChanged: (value) {
                _searchDebounce?.cancel();
                setState(() {});
                _searchDebounce = Timer(const Duration(milliseconds: 300), () {
                  if (mounted) controller.setSearchQuery(value);
                });
              },
              decoration: InputDecoration(
                labelText: 'Cari',
                hintText: 'Nama bahan makanan atau catatan...',
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_searchController.text.isNotEmpty)
                      IconButton(
                        onPressed: () {
                          _searchDebounce?.cancel();
                          _searchController.clear();
                          controller.setSearchQuery('');
                          setState(() {});
                        },
                        icon: const Icon(Icons.clear),
                        tooltip: 'Bersihkan pencarian',
                      ),
                    IconButton(
                      key: const Key('graveyard-search-submit'),
                      onPressed: () {
                        _searchDebounce?.cancel();
                        controller.setSearchQuery(_searchController.text);
                      },
                      icon: const Icon(Icons.arrow_forward),
                      tooltip: 'Cari',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text('KATEGORI', style: PnType.label(context)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in graveyardCategories.entries)
                  ChoiceChip(
                    key: Key('graveyard-cat-${entry.key.isEmpty ? 'ALL' : entry.key}'),
                    label: Text(entry.value),
                    selected: controller.selectedCategory == entry.key,
                    selectedColor: palette.highlight(PnTone.blood),
                    onSelected: (_) => controller.setCategory(entry.key),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('graveyard-filter-button'),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: controller.activeAdvancedFilterCount > 0 ? palette.blood : palette.line,
                        width: 2,
                      ),
                      foregroundColor:
                          controller.activeAdvancedFilterCount > 0 ? palette.blood : theme.colorScheme.onSurface,
                    ),
                    onPressed: () => _showAdvancedFilterSheet(context, controller),
                    icon: const Icon(Icons.tune, size: 18),
                    label: Text(
                      controller.activeAdvancedFilterCount > 0
                          ? 'Alasan & tanggal (${controller.activeAdvancedFilterCount})'
                          : 'Alasan & tanggal',
                    ),
                  ),
                ),
              ],
            ),
            if (controller.activeAdvancedFilterCount > 0) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (controller.selectedReason.isNotEmpty)
                    InputChip(
                      key: const Key('graveyard-active-reason-chip'),
                      label: Text(
                        GraveyardChoices.labelFor(GraveyardChoices.reasons, controller.selectedReason),
                      ),
                      deleteIcon: const Icon(Icons.close, size: 16),
                      onDeleted: () => controller.setReason(''),
                    ),
                  if (controller.dateFrom != null || controller.dateTo != null)
                    InputChip(
                      key: const Key('graveyard-active-date-chip'),
                      label: Text(
                        '${controller.dateFrom == null ? '...' : formatGraveyardDate(formatIsoDate(controller.dateFrom!))} – ${controller.dateTo == null ? '...' : formatGraveyardDate(formatIsoDate(controller.dateTo!))}',
                      ),
                      deleteIcon: const Icon(Icons.close, size: 16),
                      onDeleted: () => controller.setDateRange(null, null),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(
    BuildContext context,
    GraveyardController controller,
    ThemeData theme,
    PnPalette palette,
  ) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 36, 20, 32),
        child: Column(
          children: [
            Text(
              'Graveyard Masih Kosong!',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(fontSize: 24),
            ),
            const SizedBox(height: 10),
            Text(
              controller.hasActiveFilter
                  ? 'Tidak ada catatan limbah yang sesuai dengan pencarian atau filter.'
                  : 'Belum ada bahan makanan yang masuk ke Graveyard. Seluruh bahan di dapurmu masih aman atau '
                      'berhasil diselamatkan di Death Clock.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(fontSize: 14, height: 1.55),
            ),
            const SizedBox(height: 20),
            if (controller.hasActiveFilter)
              OutlinedButton(
                onPressed: () => _resetFilters(controller),
                child: const Text('Tampilkan semua'),
              )
            else
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton(
                    key: const Key('graveyard-empty-add'),
                    onPressed: () => _openCreateForm(controller),
                    child: const Text('+ Catat Limbah Pertama'),
                  ),
                  OutlinedButton(
                    key: const Key('graveyard-open-death-clock'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const DeathClockScreen()),
                    ),
                    child: const Text('Buka Pantry Death Clock'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemCard(GraveyardController controller, GraveyardItem item) =>
      GraveyardItemCard(
        item: item,
        selectionMode: controller.selectionMode,
        selected: controller.isSelected(item.id),
        onTap: controller.selectionMode
            ? () => controller.toggleItemSelection(item.id)
            : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => GraveyardDetailScreen(
                      itemId: item.id,
                      initialItem: item,
                      onUpdated: controller.applyUpdatedItem,
                      onDeleted: (_) => controller.loadAll(),
                    ),
                  ),
                ),
        onLongPress: controller.selectionMode
            ? null
            : () => controller.enterSelectionMode(initialItemId: item.id),
        onEdit: () => _openEditForm(controller, item),
        onDelete: () => _confirmAndDelete(controller, item),
      );
}

class _BatchSelectionBar extends StatelessWidget {
  const _BatchSelectionBar({
    required this.controller,
    required this.theme,
    required this.palette,
    required this.onDeleteSelected,
  });

  final GraveyardController controller;
  final ThemeData theme;
  final PnPalette palette;
  final VoidCallback onDeleteSelected;

  @override
  Widget build(BuildContext context) {
    final selectedCount = controller.selectedCount;
    return Card(
      key: const Key('graveyard-batch-bar'),
      margin: EdgeInsets.zero,
      color: palette.raised.withValues(alpha: 0.7),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  key: const Key('graveyard-select-all-btn'),
                  onPressed: controller.toggleSelectAllVisible,
                  child: Text(
                    controller.allVisibleSelected
                        ? 'Batal pilih semua'
                        : 'Pilih semua',
                  ),
                ),
                Text(
                  '$selectedCount dipilih',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  key: const Key('graveyard-select-cancel-btn'),
                  onPressed: controller.exitSelectionMode,
                  child: const Text('Batal'),
                ),
                const SizedBox(width: 6),
                FilledButton.icon(
                  key: const Key('graveyard-batch-delete-btn'),
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.blood,
                    foregroundColor: theme.colorScheme.onError,
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                  onPressed: (selectedCount == 0 || controller.batchDeleting)
                      ? null
                      : onDeleteSelected,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: Text('Hapus ($selectedCount)'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
        child: Column(
          children: [
            Text(
              'Data tidak bisa dimuat',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 21),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 18),
            FilledButton(
              key: const Key('graveyard-retry'),
              onPressed: onRetry,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu "Yang kamu dapatkan" di halaman tamu situs.
class _GuestBenefits extends StatelessWidget {
  const _GuestBenefits();

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final theme = Theme.of(context);
    final rows = [
      ('Kubur', palette.blood, 'Pindahkan bahan busuk langsung dari Death Clock, lengkap dengan alasan pembuangannya.'),
      ('Kerugian', palette.ember, 'Total uang yang ikut terbuang, per bulan dan sepanjang waktu.'),
      ('Emisi CO₂', palette.frost, 'Estimasi jejak karbon dari bahan yang berakhir di tempat sampah.'),
    ];
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('YANG KAMU DAPATKAN', style: PnType.label(context, color: palette.blood, size: 12)),
            for (final (label, color, text) in rows) ...[
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 112,
                    child: Align(alignment: Alignment.centerLeft, child: PnBadge(label: label, color: color)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(text, style: theme.textTheme.bodySmall?.copyWith(fontSize: 14))),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
