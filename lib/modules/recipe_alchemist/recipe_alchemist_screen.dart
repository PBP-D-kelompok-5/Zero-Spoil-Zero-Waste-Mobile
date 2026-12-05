import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../widgets/login_required.dart';
import 'models/recipe_choices.dart';
import 'recipe_list_view.dart';
import 'recipe_search_view.dart';

/// Modul 2 · Recipe Alchemist, milik Nuno.
///
/// Tiga tab:
/// - **Cari**: resep dari bahan lewat Spoonacular + resep lokal (`GET search/`), boleh tamu
///   (menyimpan resep butuh login);
/// - **Koleksi Saya**: resep milik sendiri (`GET ?scope=mine`), tamu diminta masuk;
/// - **Komunitas**: resep publik (`GET ?scope=community`), boleh tamu.
class RecipeAlchemistScreen extends StatelessWidget {
  const RecipeAlchemistScreen({super.key});

  static const title = 'Recipe Alchemist';

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.select<ApiClient, bool>((api) => api.isLoggedIn);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(title),
          bottom: TabBar(
            tabs: [
              const Tab(text: 'Cari'),
              Tab(text: RecipeScope.mine.label),
              Tab(text: RecipeScope.community.label),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            const RecipeSearchView(),
            if (loggedIn)
              const RecipeListView(scope: RecipeScope.mine)
            else
              const LoginRequired(
                message:
                    'Koleksi resep bersifat pribadi. Masuk dulu untuk melihatnya.',
              ),
            // Kunci berganti saat login/logout supaya penanda "milik saya" ikut diperbarui.
            RecipeListView(
              key: ValueKey('community-$loggedIn'),
              scope: RecipeScope.community,
            ),
          ],
        ),
      ),
    );
  }
}