import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../modules/module_registry.dart';
import '../theme/app_theme.dart';
import '../widgets/pn/pn_page.dart';
import '../widgets/pn/pn_widgets.dart';
import '../widgets/pn/print_border.dart';
import 'login_screen.dart';
import 'register_screen.dart';

/// Nama ilustrasi garis per nomor modul (assets/illustrations).
const moduleIllustrations = {
  1: 'death_clock',
  2: 'recipe_alchemist',
  3: 'dead_drop',
  4: 'graveyard',
  5: 'preservation_grimoire',
};

/// Teks tautan di kartu fitur, sama dengan beranda situs.
const _moduleLinks = {
  1: 'Buka Death Clock →',
  2: 'Buka Alchemist →',
  3: 'Buka Dead Drop →',
  4: 'Buka Graveyard →',
  5: 'Jelajahi panduan →',
};

/// Contoh isi kulkas di kartu pratinjau beranda (bukan data pengguna),
/// sama dengan `PREVIEW_ITEMS` di `main/views.py`.
const _previewItems = [
  (name: 'Bayam', category: 'Sayur', daysLeft: 0, percent: 0.06, status: 'Flatlining', tone: PnTone.blood),
  (name: 'Susu UHT', category: 'Produk Susu', daysLeft: 2, percent: 0.28, status: 'Critical', tone: PnTone.ember),
  (name: 'Telur ayam', category: 'Protein', daysLeft: 12, percent: 0.82, status: 'Stable', tone: PnTone.ecto),
];

/// Beranda, mengikuti halaman depan situs: hero, pratinjau Death Clock,
/// kartu kelima fitur yang bisa digeser, dan ajakan daftar untuk tamu.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _modulesKey = GlobalKey();

  void _scrollToModules() {
    final target = _modulesKey.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic);
    }
  }

  void _push(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final user = context.watch<ApiClient>().user;

    return PnPageList(
      children: [
        PnHero(
          key: const Key('home-hero'),
          eyebrow: 'Sustainable Living · Food Waste',
          title: 'Bangkitkan sisa bahan. Kuburkan food waste.',
          highlight: 'Kuburkan',
          lead: 'Pantry Necromancer membantu anak kost dan pemula masak memantau umur bahan di kulkas, '
              'menemukan resep penyelamat, dan berbagi surplus sebelum terbuang.',
          actions: user == null
              ? [
                  FilledButton(
                    key: const Key('home-start'),
                    onPressed: () => _push(const RegisterScreen()),
                    child: const Text('Mulai gratis'),
                  ),
                  OutlinedButton(
                    key: const Key('home-see-features'),
                    onPressed: _scrollToModules,
                    child: const Text('Lihat fitur'),
                  ),
                ]
              : [
                  FilledButton(
                    key: const Key('home-see-features'),
                    onPressed: _scrollToModules,
                    child: const Text('Lihat fitur'),
                  ),
                ],
        ),
        if (user != null) ...[
          const SizedBox(height: 18),
          Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'Masuk sebagai '),
              TextSpan(text: user.username, style: TextStyle(color: palette.ink, fontWeight: FontWeight.w700)),
              const TextSpan(text: '.'),
            ]),
            key: const Key('home-signed-in'),
            style: theme.textTheme.bodySmall?.copyWith(color: palette.muted, fontSize: 14),
          ),
        ],
        const SizedBox(height: 32),
        const _DeathClockPreview(),
        const SizedBox(height: 36),
        KeyedSubtree(key: _modulesKey, child: const _ModuleRow()),
        if (user == null) ...[
          const SizedBox(height: 40),
          _GuestCallToAction(
            onRegister: () => _push(const RegisterScreen()),
            onLogin: () => _push(const LoginScreen(popOnSuccess: true)),
          ),
        ],
      ],
    );
  }
}

/// Kartu "Kulkas lantai 2": contoh tampilan Death Clock.
class _DeathClockPreview extends StatelessWidget {
  const _DeathClockPreview();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('DEATH CLOCK', style: PnType.label(context, color: palette.ecto, size: 12)),
                      const SizedBox(height: 4),
                      Text('Kulkas lantai 2', style: theme.textTheme.titleLarge?.copyWith(fontSize: 19)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                PnBadge(label: 'Contoh tampilan', color: palette.muted),
              ],
            ),
            for (final item in _previewItems) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: palette.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.line.withValues(alpha: 0.7), width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.name, style: theme.textTheme.titleMedium),
                              Text(item.category, style: theme.textTheme.bodySmall?.copyWith(color: palette.muted)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            PnBadge(label: item.status, color: palette.tone(item.tone)),
                            const SizedBox(height: 6),
                            Text(
                              item.daysLeft == 0 ? 'hari ini' : '${item.daysLeft} hari lagi',
                              style: theme.textTheme.bodySmall?.copyWith(color: palette.muted),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    PnMeter(value: item.percent, color: palette.tone(item.tone)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Kelima kartu fitur dalam satu baris yang bisa digeser ke samping.
class _ModuleRow extends StatelessWidget {
  const _ModuleRow();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: const Key('home-modules'),
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: const EdgeInsets.only(right: 8, bottom: 8),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final module in appModules) ...[
              SizedBox(width: 214, child: _FeatureCard(module: module)),
              if (module != appModules.last) const SizedBox(width: 16),
            ],
          ],
        ),
      ),
    );
  }
}

/// Kartu fitur: garis warna di atas, panel halftone + ilustrasi, nomor,
/// judul, deskripsi, lalu tautan berbentuk label.
class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.module});

  final ModuleInfo module;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final tone = palette.tone(module.tone);
    final shape = PrintBorder(
      side: BorderSide(color: palette.line, width: 1.5),
      radius: 8,
      shadowOffset: 5,
      shadowColor: palette.shadow,
      accent: tone,
    );
    return Card(
      key: Key('home-module-${module.number}'),
      margin: EdgeInsets.zero,
      shape: shape,
      child: InkWell(
        customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        onTap: () => module.open(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HalftonePanel(illustration: moduleIllustrations[module.number] ?? 'death_clock', color: tone),
              const SizedBox(height: 14),
              Text(
                module.number.toString().padLeft(2, '0'),
                style: theme.textTheme.displaySmall?.copyWith(fontSize: 34, height: 0.9, color: tone),
              ),
              const SizedBox(height: 12),
              Text(module.title, style: theme.textTheme.titleLarge?.copyWith(fontSize: 20, height: 1.1)),
              const SizedBox(height: 8),
              Text(module.description, style: theme.textTheme.bodySmall?.copyWith(fontSize: 13.5, height: 1.5)),
              const Spacer(),
              const SizedBox(height: 14),
              PnBadge(label: _moduleLinks[module.number] ?? 'Buka fitur →', color: tone),
            ],
          ),
        ),
      ),
    );
  }
}

/// Panel bertekstur titik selebar kartu dengan ilustrasi di tengah.
class _HalftonePanel extends StatelessWidget {
  const _HalftonePanel({required this.illustration, required this.color});

  final String illustration;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 104,
      width: double.infinity,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withValues(alpha: 0.1), palette.card),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: palette.line, width: 1.5),
        image: DecorationImage(
          image: const AssetImage(PnAssets.dots),
          repeat: ImageRepeat.repeat,
          scale: 2,
          colorFilter: ColorFilter.mode(color.withValues(alpha: dark ? 0.3 : 0.35), BlendMode.srcIn),
        ),
      ),
      child: Image.asset(
        PnAssets.illustration(illustration),
        width: 76,
        height: 76,
        color: color,
        colorBlendMode: BlendMode.srcIn,
        excludeFromSemantics: true,
      ),
    );
  }
}

class _GuestCallToAction extends StatelessWidget {
  const _GuestCallToAction({required this.onRegister, required this.onLogin});

  final VoidCallback onRegister;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const Key('home-guest-cta'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
        child: Column(
          children: [
            Text(
              'Siap membangkitkan isi kulkasmu?',
              textAlign: TextAlign.center,
              style: PnType.heading(context, size: 28),
            ),
            const SizedBox(height: 12),
            Text(
              'Daftar dalam semenit. Inventaris dan riwayat limbahmu bersifat privat.',
              textAlign: TextAlign.center,
              style: PnType.lead(context),
            ),
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton(onPressed: onRegister, child: const Text('Buat akun')),
                TextButton(onPressed: onLogin, child: const Text('Sudah punya akun? Masuk')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
