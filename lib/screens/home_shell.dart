import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/pn/pn_widgets.dart';
import '../widgets/pn/print_border.dart';
import 'account_screen.dart';
import 'home_screen.dart';

/// Kerangka utama: bottom navigation (Beranda, Akun) dan drawer (lima modul).
/// Halaman modul dibuka di atas kerangka ini dengan tombol kembali.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    return Scaffold(
      appBar: AppBar(title: _index == 0 ? const _Wordmark() : const Text('Akun')),
      drawer: const AppDrawer(),
      body: IndexedStack(
        index: _index,
        children: const [HomeScreen(), AccountScreen()],
      ),
      bottomNavigationBar: DecoratedBox(
        // Garis ganda di atas nav bawah, seperti footer situs.
        position: DecorationPosition.foreground,
        decoration: ShapeDecoration(shape: DoubleRuleBorder(color: palette.line, top: true)),
        child: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Akun',
          ),
        ],
        ),
      ),
    );
  }
}

/// Logo + "Pantry Necromancer" di app bar beranda (kata kedua berwarna ecto).
class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final style = Theme.of(context).appBarTheme.titleTextStyle ?? Theme.of(context).textTheme.titleLarge;
    return Semantics(
      label: 'Pantry Necromancer',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.asset(PnAssets.icon, width: 30, height: 30),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text.rich(
              TextSpan(children: [
                const TextSpan(text: 'Pantry '),
                TextSpan(text: 'Necromancer', style: TextStyle(color: palette.ecto)),
              ]),
              style: style,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
