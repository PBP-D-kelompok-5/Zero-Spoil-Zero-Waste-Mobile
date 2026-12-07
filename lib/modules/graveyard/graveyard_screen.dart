import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../theme/app_theme.dart';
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
      return Scaffold(
        appBar: AppBar(title: const Text('The Graveyard')),
        body: const LoginRequired(
          message:
              'Data riwayat limbah bersifat pribadi. Masuk dulu untuk melihatnya.',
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('The Graveyard'),
        actions: [
          IconButton(
            onPressed: controller.loading ? null : controller.loadAll,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('graveyard-add-fab'),
        backgroundColor: palette.blood,
        foregroundColor: theme.colorScheme.onError,
        onPressed: () => _openCreateForm(controller),
        icon: const Icon(Icons.add),
        label: const Text('Catat Limbah'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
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
                          _searchDebounce = Timer(
                            const Duration(milliseconds: 300),
                            () {
                              if (mounted) controller.setSearchQuery(value);
                            },
                          );
                        },
                        decoration: InputDecoration(
                          hintText: 'Cari nama bahan atau catatan...',
                          prefixIcon: const Icon(Icons.search),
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
                                  controller.setSearchQuery(
                                    _searchController.text,
                                  );
                                },
                                icon: const Icon(Icons.arrow_forward),
                                tooltip: 'Cari',
                              ),
                            ],
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      key: const Key('graveyard-filter-button'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 13,
                        ),
                        side: BorderSide(
                          color: controller.activeAdvancedFilterCount > 0
                              ? palette.blood
                              : theme.colorScheme.outline,
                          width: 1.4,
                        ),
                        foregroundColor:
                            controller.activeAdvancedFilterCount > 0
                                ? palette.blood
                                : theme.colorScheme.onSurface,
                      ),
                      onPressed: () =>
                          _showAdvancedFilterSheet(context, controller),
                      icon: const Icon(Icons.tune, size: 18),
                      label: Text(
                        controller.activeAdvancedFilterCount > 0
                            ? 'Filter (${controller.activeAdvancedFilterCount})'
                            : 'Filter',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final entry in graveyardCategories.entries)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            key: Key(
                              'graveyard-cat-${entry.key.isEmpty ? 'ALL' : entry.key}',
                            ),
                            label: Text(entry.value),
                            selected: controller.selectedCategory == entry.key,
                            selectedColor: palette.blood.withValues(alpha: 0.22),
                            side: BorderSide(
                              color: controller.selectedCategory == entry.key
                                  ? palette.blood
                                  : theme.colorScheme.outline
                                      .withValues(alpha: 0.5),
                            ),
                            onSelected: (_) =>
                                controller.setCategory(entry.key),
                          ),
                        ),
                    ],
                  ),
                ),
                if (controller.activeAdvancedFilterCount > 0) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (controller.selectedReason.isNotEmpty)
                          InputChip(
                            key: const Key('graveyard-active-reason-chip'),
                            label: Text(
                              GraveyardChoices.labelFor(
                                GraveyardChoices.reasons,
                                controller.selectedReason,
                              ),
                            ),
                            deleteIcon: const Icon(Icons.close, size: 16),
                            onDeleted: () => controller.setReason(''),
                          ),
                        if (controller.dateFrom != null ||
                            controller.dateTo != null)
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
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: _buildListArea(context, controller, theme, palette),
          ),
        ],
      ),
    );
  }

  Widget _buildListArea(
    BuildContext context,
    GraveyardController controller,
    ThemeData theme,
    PnPalette palette,
  ) {
    final items = controller.items;

    if (controller.loading && items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (controller.error != null && items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: palette.blood),
              const SizedBox(height: 12),
              Text(
                controller.error!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('graveyard-retry'),
                onPressed: controller.loadAll,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 600;
        return RefreshIndicator(
          onRefresh: controller.loadAll,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
            children: [
              if (controller.loading) ...[
                LinearProgressIndicator(color: palette.blood),
                const SizedBox(height: 12),
              ],
              if (controller.isOfflineCache) ...[
                Container(
                  key: const Key('graveyard-offline-banner'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: palette.ember.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: palette.ember),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.wifi_off_outlined,
                        size: 18,
                        color: palette.ember,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Menampilkan data tersimpan sementara (offline).',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: palette.ember),
                        ),
                      ),
                      TextButton(
                        onPressed: controller.loadAll,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              ] else if (controller.error != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: palette.blood.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: palette.blood),
                  ),
                  child: Text(
                    controller.error!,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: palette.blood),
                  ),
                ),
              ],
              GraveyardSummaryCard(
                items: items,
                analytics: controller.analytics,
                isWide: isWide,
              ),
              if (controller.wrappedSlides.isNotEmpty) ...[
                const SizedBox(height: 16),
                HauntingWrappedCarousel(slides: controller.wrappedSlides),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Batu Nisan Pangan (${items.length})',
                    style: theme.textTheme.titleMedium,
                  ),
                  if (controller.hasActiveFilter)
                    TextButton(
                      key: const Key('graveyard-reset-filter'),
                      onPressed: () => _resetFilters(controller),
                      child: const Text('Reset'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (items.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.delete_sweep_outlined,
                        size: 44,
                        color: palette.muted,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        controller.hasActiveFilter
                            ? 'Tidak ada catatan limbah yang sesuai dengan pencarian atau filter.'
                            : 'Belum ada bahan makanan yang masuk ke Graveyard.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: palette.muted,
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (controller.hasActiveFilter)
                        OutlinedButton(
                          onPressed: () => _resetFilters(controller),
                          child: const Text('Tampilkan semua'),
                        )
                      else ...[
                        FilledButton.icon(
                          key: const Key('graveyard-empty-add'),
                          style: FilledButton.styleFrom(
                            backgroundColor: palette.blood,
                            foregroundColor: theme.colorScheme.onError,
                          ),
                          onPressed: () => _openCreateForm(controller),
                          icon: const Icon(Icons.add),
                          label: const Text('Catat Limbah Pertama'),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          key: const Key('graveyard-open-death-clock'),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const DeathClockScreen(),
                            ),
                          ),
                          icon: const Icon(Icons.hourglass_bottom),
                          label: const Text('Buka Pantry Death Clock'),
                        ),
                      ],
                    ],
                  ),
                )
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
          ),
        );
      },
    );
  }

  Widget _buildItemCard(GraveyardController controller, GraveyardItem item) =>
      GraveyardItemCard(
        item: item,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => GraveyardDetailScreen(
              itemId: item.id,
              initialItem: item,
              onUpdated: controller.applyUpdatedItem,
              onDeleted: (_) => controller.loadAll(),
            ),
          ),
        ),
        onEdit: () => _openEditForm(controller, item),
        onDelete: () => _confirmAndDelete(controller, item),
      );
}
