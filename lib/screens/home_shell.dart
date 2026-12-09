import 'package:flutter/material.dart';

import '../widgets/pn/pn_page.dart';
import 'home_screen.dart';

/// Kerangka utama, seperti situs: kop dengan tombol Siang/Malam dan menu ☰
/// (lima fitur + akun). Halaman fitur dibuka di atasnya dengan kop yang sama.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) => const PnScaffold(body: HomeScreen());
}
