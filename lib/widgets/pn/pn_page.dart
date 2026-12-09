import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../modules/module_registry.dart';
import '../../screens/account_screen.dart';
import '../../screens/login_screen.dart';
import '../../screens/register_screen.dart';
import '../../theme/app_theme.dart';
import '../../theme/theme_controller.dart';
import 'pn_widgets.dart';
import 'print_border.dart';

/// Kerangka halaman seperti situs: kop (logo, tombol Siang/Malam, tombol ☰)
/// dan menu yang turun dari kop. Tidak ada nav bawah atau drawer.
///
/// [activeModule] = nomor fitur halaman ini (1–5) supaya tautannya di menu
/// tampak aktif; kosongkan untuk beranda dan halaman lain.
class PnScaffold extends StatefulWidget {
  const PnScaffold({
    super.key,
    required this.body,
    this.activeModule,
    this.floatingActionButton,
    this.bottomNavigationBar,
  });

  final Widget body;
  final int? activeModule;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;

  @override
  State<PnScaffold> createState() => _PnScaffoldState();
}

class _PnScaffoldState extends State<PnScaffold> {
  bool _menuOpen = false;

  void _setMenu(bool open) => setState(() => _menuOpen = open);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_menuOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _menuOpen) _setMenu(false);
      },
      child: Scaffold(
        appBar: PnHeader(menuOpen: _menuOpen, onMenuPressed: () => _setMenu(!_menuOpen)),
        floatingActionButton: _menuOpen ? null : widget.floatingActionButton,
        bottomNavigationBar: widget.bottomNavigationBar,
        body: Stack(
          children: [
            Positioned.fill(child: widget.body),
            if (_menuOpen) ...[
              Positioned.fill(
                child: GestureDetector(
                  key: const Key('nav-menu-barrier'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _setMenu(false),
                  child: ColoredBox(color: Colors.black.withValues(alpha: 0.35)),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: PnNavMenu(
                  activeModule: widget.activeModule,
                  onClose: () => _setMenu(false),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Kop situs versi HP: logo + "Pantry Necromancer", tombol tema, tombol menu.
class PnHeader extends StatelessWidget implements PreferredSizeWidget {
  const PnHeader({super.key, required this.menuOpen, required this.onMenuPressed});

  final bool menuOpen;
  final VoidCallback onMenuPressed;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return AppBar(
      toolbarHeight: 64,
      automaticallyImplyLeading: false,
      titleSpacing: canPop ? 0 : 16,
      title: Row(
        children: [
          if (canPop) const BackButton(),
          const Flexible(child: PnWordmark()),
        ],
      ),
      actions: [
        const PnThemeToggle(),
        const SizedBox(width: 10),
        _MenuButton(open: menuOpen, onPressed: onMenuPressed),
        const SizedBox(width: 16),
      ],
    );
  }
}

/// Logo + "Pantry Necromancer" (kata kedua hijau). Ketuk untuk ke beranda.
class PnWordmark extends StatelessWidget {
  const PnWordmark({super.key, this.size = 17});

  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final style = Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: size, height: 1.05);
    return Semantics(
      button: true,
      label: 'Pantry Necromancer, ke beranda',
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('nav-home'),
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context).popUntil((route) => route.isFirst),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(PnAssets.icon, width: 30, height: 30),
            ),
            const SizedBox(width: 9),
            Flexible(
              child: Text.rich(
                TextSpan(children: [
                  const TextSpan(text: 'Pantry '),
                  TextSpan(text: 'Necromancer', style: TextStyle(color: palette.ecto)),
                ]),
                style: style,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tombol pil "MALAM"/"SIANG" dengan ikon bulan/matahari, seperti di situs.
class PnThemeToggle extends StatelessWidget {
  const PnThemeToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: 'Ganti tema tampilan Siang atau Malam',
      excludeSemantics: true,
      child: Tooltip(
        message: 'Ubah suasana Siang / Malam',
        child: InkWell(
          key: const Key('theme-toggle'),
          borderRadius: BorderRadius.circular(999),
          onTap: ThemeController.toggle,
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              color: palette.raised,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: palette.line, width: 1.5),
              boxShadow: [BoxShadow(color: palette.shadow, offset: const Offset(2, 2))],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                  size: 17,
                  color: dark ? palette.hex : palette.ember,
                ),
                const SizedBox(width: 6),
                Text(
                  dark ? 'MALAM' : 'SIANG',
                  style: AppTheme.mono(context).copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: palette.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({required this.open, required this.onPressed});

  final bool open;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    return Tooltip(
      message: open ? 'Tutup menu' : 'Buka menu',
      child: Material(
        color: palette.card,
        shape: PrintBorder(
          side: BorderSide(color: palette.line, width: 2),
          radius: 6,
          shadowOffset: 3,
          shadowColor: palette.shadow,
        ),
        child: InkWell(
          key: const Key('nav-menu'),
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          onTap: onPressed,
          child: SizedBox(
            width: 46,
            height: 40,
            child: Icon(open ? Icons.close : Icons.menu, size: 22, color: palette.ink),
          ),
        ),
      ),
    );
  }
}

/// Panel menu HP situs: lima fitur, lalu akun (atau Masuk/Daftar).
class PnNavMenu extends StatelessWidget {
  const PnNavMenu({super.key, this.activeModule, required this.onClose});

  final int? activeModule;
  final VoidCallback onClose;

  void _openModule(BuildContext context, ModuleInfo module) {
    onClose();
    if (module.number == activeModule) return;
    final navigator = Navigator.of(context);
    navigator.popUntil((route) => route.isFirst);
    navigator.push(module.route());
  }

  void _push(BuildContext context, Widget screen) {
    onClose();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Future<void> _logout(BuildContext context, ApiClient api) async {
    onClose();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await api.logout();
      messenger.showSnackBar(const SnackBar(content: Text('Kamu sudah keluar. Sampai jumpa lagi!')));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final theme = Theme.of(context);
    ApiClient? api;
    try {
      api = context.watch<ApiClient>();
    } catch (_) {
      api = null;
    }
    final user = api?.user;

    return Material(
      color: palette.background,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: ShapeDecoration(shape: DoubleRuleBorder(color: palette.line)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final module in appModules)
                _NavLink(
                  key: Key('menu-module-${module.number}'),
                  label: module.title,
                  active: module.number == activeModule,
                  onTap: () => _openModule(context, module),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Divider(height: 1, color: palette.line.withValues(alpha: 0.6)),
              ),
              if (user != null)
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        key: const Key('menu-account'),
                        borderRadius: BorderRadius.circular(4),
                        onTap: () => _push(context, const AccountScreen()),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                          child: Row(
                            children: [
                              PnAvatar(name: user.username),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  user.username,
                                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      key: const Key('menu-logout'),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                      onPressed: () => _logout(context, api!),
                      child: const Text('Keluar'),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('menu-login'),
                        onPressed: () => _push(context, const LoginScreen(popOnSuccess: true)),
                        child: const Text('Masuk'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        key: const Key('menu-register'),
                        onPressed: () => _push(context, const RegisterScreen()),
                        child: const Text('Daftar'),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  key: const Key('menu-account-settings'),
                  onPressed: () => _push(context, const AccountScreen()),
                  child: Text(
                    'AKUN & SERVER',
                    style: AppTheme.mono(context).copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: palette.muted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavLink extends StatelessWidget {
  const _NavLink({super.key, required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    return Semantics(
      selected: active,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(3),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
          decoration: active
              ? BoxDecoration(
                  color: palette.highlight(PnTone.ecto),
                  borderRadius: BorderRadius.circular(3),
                  border: Border(bottom: BorderSide(color: palette.line, width: 2)),
                )
              : null,
          child: Text(
            label.toUpperCase(),
            style: AppTheme.mono(context).copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: active ? palette.ink : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// Avatar huruf pertama (kotak bergaris ungu), `pn-avatar` situs.
class PnAvatar extends StatelessWidget {
  const PnAvatar({super.key, required this.name, this.size = 32});

  final String? name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final letter = (name == null || name!.isEmpty) ? '?' : name!.characters.first.toUpperCase();
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: palette.hex.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: palette.hex, width: 1.5),
        ),
        child: Text(
          letter,
          style: AppTheme.mono(context).copyWith(
            fontSize: size * 0.42,
            fontWeight: FontWeight.w700,
            color: palette.hex,
          ),
        ),
      ),
    );
  }
}

/// Pembuka halaman situs: label kecil (opsional), judul besar Grenze dengan
/// stabilo pada [highlight], paragraf pengantar, lalu tombol-tombol.
class PnHero extends StatelessWidget {
  const PnHero({
    super.key,
    required this.title,
    this.highlight,
    this.tone = PnTone.ecto,
    this.eyebrow,
    this.lead,
    this.actions = const [],
    this.titleSize,
  });

  final String title;
  final String? highlight;
  final PnTone tone;
  final String? eyebrow;
  final String? lead;
  final List<Widget> actions;
  final double? titleSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null) ...[
          PnBadge(label: eyebrow!, color: palette.tone(tone)),
          const SizedBox(height: 18),
        ],
        PnHighlightedText(
          title,
          highlight: highlight,
          color: palette.highlight(tone),
          style: PnType.display(context, size: titleSize),
        ),
        if (lead != null) ...[
          const SizedBox(height: 14),
          Text(lead!, style: PnType.lead(context)),
        ],
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 22),
          Wrap(spacing: 10, runSpacing: 10, children: actions),
        ],
        if (theme.brightness == Brightness.light) const SizedBox(height: 2),
      ],
    );
  }
}

/// Ukuran tipografi situs (`pn-display`, `pn-heading`, `pn-lead`).
class PnType {
  PnType._();

  static TextStyle display(BuildContext context, {double? size}) =>
      Theme.of(context).textTheme.displaySmall!.copyWith(fontSize: size ?? 42, height: 1.0);

  static TextStyle heading(BuildContext context, {double? size}) =>
      Theme.of(context).textTheme.headlineLarge!.copyWith(fontSize: size ?? 30, height: 1.04);

  static TextStyle lead(BuildContext context) => Theme.of(context).textTheme.bodyLarge!.copyWith(
        fontSize: 17,
        height: 1.55,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      );

  /// Label kecil Space Mono kapital, seperti `pn-label` / eyebrow.
  static TextStyle label(BuildContext context, {Color? color, double size = 11}) =>
      AppTheme.mono(context).copyWith(
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: size * 0.06,
        color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
      );
}

/// Ubin ringkasan (`dc-tile`): label bertitik warna, angka besar, keterangan.
class PnStatTile extends StatelessWidget {
  const PnStatTile({
    super.key,
    required this.label,
    required this.value,
    required this.tone,
    this.hint,
    this.active = false,
    this.onTap,
    this.valueKey,
  });

  final String label;
  final String value;
  final PnTone tone;
  final String? hint;
  final bool active;
  final VoidCallback? onTap;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final theme = Theme.of(context);
    final color = palette.tone(tone);
    final shape = PrintBorder(
      side: BorderSide(color: palette.line, width: 1.5),
      radius: 8,
      shadowOffset: 4,
      shadowColor: active ? color : palette.shadow,
    );
    return Semantics(
      button: onTap != null,
      selected: active,
      child: Material(
        color: active ? Color.alphaBlend(color.withValues(alpha: 0.16), palette.card) : palette.card,
        shape: shape,
        child: InkWell(
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(label.toUpperCase(), style: PnType.label(context, color: color, size: 11.5)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  value,
                  key: valueKey,
                  style: theme.textTheme.displaySmall?.copyWith(fontSize: 36, height: 0.95),
                ),
                if (hint != null) ...[
                  const SizedBox(height: 6),
                  Text(hint!, style: theme.textTheme.bodySmall?.copyWith(color: palette.muted, fontSize: 12.5)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dua kolom ubin (grid 2 kolom situs di HP).
class PnTileGrid extends StatelessWidget {
  const PnTileGrid({super.key, required this.children, this.spacing = 12});

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      rows.add(IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: children[i]),
            SizedBox(width: spacing),
            Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox()),
          ],
        ),
      ));
      if (i + 2 < children.length) rows.add(SizedBox(height: spacing));
    }
    return Column(mainAxisSize: MainAxisSize.min, children: rows);
  }
}

/// Judul bagian (`pn-heading` kecil) dengan keterangan jumlah di kanan,
/// mis. "Inventaris aktif · 45 bahan".
class PnSectionHeader extends StatelessWidget {
  const PnSectionHeader({super.key, required this.title, this.trailing, this.eyebrow, this.titleKey});

  final String title;
  final String? trailing;
  final String? eyebrow;
  final Key? titleKey;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (eyebrow != null) ...[
          Text(eyebrow!.toUpperCase(), style: PnType.label(context, color: palette.muted)),
          const SizedBox(height: 6),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(title, key: titleKey, style: PnType.heading(context, size: 28)),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(trailing!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: palette.muted)),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Catatan tempel (`pn-alert`): garis kiri tebal berwarna + bayangan tone.
class PnAlert extends StatelessWidget {
  const PnAlert({super.key, required this.tone, this.title, this.message, this.child});

  final PnTone tone;
  final String? title;
  final String? message;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final theme = Theme.of(context);
    final color = palette.tone(tone);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 13, 14, 13),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(4),
        border: Border(
          left: BorderSide(color: color, width: 6),
          top: BorderSide(color: color, width: 1.5),
          right: BorderSide(color: color, width: 1.5),
          bottom: BorderSide(color: color, width: 1.5),
        ),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.55), offset: const Offset(3, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null)
            Text(title!, style: theme.textTheme.titleSmall?.copyWith(fontSize: 15)),
          if (title != null && (message != null || child != null)) const SizedBox(height: 4),
          if (message != null) Text(message!, style: theme.textTheme.bodyMedium?.copyWith(fontSize: 14)),
          ?child,
        ],
      ),
    );
  }
}

/// Kaki halaman situs: garis ganda lalu identitas kelompok.
class PnFooter extends StatelessWidget {
  const PnFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = PnPalette.of(context);
    final style = PnType.label(context, color: palette.muted, size: 11).copyWith(
      fontWeight: FontWeight.w400,
      letterSpacing: 0.3,
      height: 1.6,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const PnDoubleRule(),
          const SizedBox(height: 20),
          Text('PBP D · Kelompok 5 · Fasilkom UI 2026/2027', style: style),
          const SizedBox(height: 4),
          Text('Repositori GitHub', style: style),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// Isi halaman bergaya situs: padding samping 16, bisa ditarik untuk muat
/// ulang, dan diakhiri kaki halaman.
class PnPageList extends StatelessWidget {
  const PnPageList({
    super.key,
    required this.children,
    this.onRefresh,
    this.footer = true,
    this.controller,
    this.padding = const EdgeInsets.fromLTRB(16, 28, 16, 24),
  });

  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final bool footer;
  final ScrollController? controller;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding,
      children: [
        ...children,
        if (footer) const PnFooter(),
      ],
    );
    if (onRefresh == null) return list;
    return RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}
