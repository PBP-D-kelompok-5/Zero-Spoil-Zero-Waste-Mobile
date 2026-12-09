import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/login_required.dart';
import '../../widgets/pn/pn_page.dart';
import 'models/recipe_choices.dart';
import 'recipe_list_view.dart';
import 'recipe_search_view.dart';

/// Modul 2 · Recipe Alchemist, milik Nuno.
///
/// Mengikuti `templates/recipe_alchemist/recipe_list.html`: hero, lalu tiga
/// tombol tab seperti situs:
/// - **Cari resep**: resep dari bahan lewat Spoonacular + resep lokal (`GET search/`),
///   boleh tamu (menyimpan resep butuh login);
/// - **Koleksi saya**: resep milik sendiri (`GET ?scope=mine`), tamu diminta masuk;
/// - **Komunitas**: resep publik (`GET ?scope=community`), boleh tamu.
class RecipeAlchemistScreen extends StatelessWidget {
  const RecipeAlchemistScreen({super.key});

  static const title = 'Recipe Alchemist';

  static const tabLabels = ['Cari resep', 'Koleksi saya', 'Komunitas'];

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.select<ApiClient, bool>((api) => api.isLoggedIn);
    return DefaultTabController(
      length: 3,
      child: PnScaffold(
        activeModule: 2,
        body: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 28, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const PnHero(
                      title: 'Ubah sisa bahan jadi hidangan.',
                      highlight: 'hidangan.',
                      lead: 'Cari resep dari bahan yang kamu punya, lalu masak sebelum mereka kedaluwarsa.',
                    ),
                    const SizedBox(height: 22),
                    const _RecipeTabs(),
                  ],
                ),
              ),
            ),
          ],
          body: TabBarView(
            children: [
              const RecipeSearchView(),
              if (loggedIn)
                const RecipeListView(scope: RecipeScope.mine)
              else
                const LoginRequired(
                  tone: PnTone.hex,
                  message: 'Koleksi resep bersifat pribadi. Masuk dulu untuk melihatnya. '
                      'Pencarian resep dan resep komunitas tetap bisa dibuka tanpa akun.',
                ),
              // Kunci berganti saat login/logout supaya penanda "milik saya" ikut diperbarui.
              RecipeListView(
                key: ValueKey('community-$loggedIn'),
                scope: RecipeScope.community,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tab berbentuk tombol cetak (`pn-btn--sm`): yang aktif hijau, lainnya kartu.
class _RecipeTabs extends StatelessWidget {
  const _RecipeTabs();

  @override
  Widget build(BuildContext context) {
    return TabBar(
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      dividerHeight: 0,
      indicator: const BoxDecoration(),
      padding: EdgeInsets.zero,
      labelPadding: const EdgeInsets.only(right: 10),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      tabs: [
        for (var i = 0; i < RecipeAlchemistScreen.tabLabels.length; i++)
          Tab(child: _TabPill(index: i, label: RecipeAlchemistScreen.tabLabels[i])),
      ],
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({required this.index, required this.label});

  final int index;
  final String label;

  @override
  Widget build(BuildContext context) {
    final controller = DefaultTabController.of(context);
    final palette = PnPalette.of(context);
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: controller.animation ?? controller,
      builder: (context, _) {
        final value = controller.animation?.value ?? controller.index.toDouble();
        final selected = (value - index).abs() < 0.5;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? palette.ecto : palette.card,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: palette.line, width: 1.5),
            boxShadow: [BoxShadow(color: palette.shadow, offset: const Offset(2, 2))],
          ),
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              fontSize: 13.5,
              color: selected ? palette.background : palette.ink,
            ),
          ),
        );
      },
    );
  }
}
