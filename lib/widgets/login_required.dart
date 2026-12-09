import 'package:flutter/material.dart';

import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import '../theme/app_theme.dart';
import 'pn/pn_page.dart';
import 'pn/pn_widgets.dart';

/// Halaman tamu untuk fitur yang datanya pribadi, seperti `guest.html` tiap
/// fitur di situs: hero berjudul fitur, ajakan masuk, dan tombol daftar.
/// Tanpa [title], tampil sebagai kartu kecil (mis. di dalam tab).
class LoginRequired extends StatelessWidget {
  const LoginRequired({
    super.key,
    required this.message,
    this.title,
    this.highlight,
    this.tone = PnTone.ecto,
    this.aside,
  });

  final String message;
  final String? title;
  final String? highlight;
  final PnTone tone;

  /// Kartu penjelasan di bawah hero (opsional).
  final Widget? aside;

  void _login(BuildContext context) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen(popOnSuccess: true)),
      );

  void _register(BuildContext context) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const RegisterScreen()),
      );

  @override
  Widget build(BuildContext context) {
    final buttons = [
      FilledButton(
        key: const Key('guest-login'),
        onPressed: () => _login(context),
        child: const Text('Masuk untuk mulai'),
      ),
      OutlinedButton(
        key: const Key('guest-register'),
        onPressed: () => _register(context),
        child: const Text('Buat akun'),
      ),
    ];

    if (title == null) {
      final theme = Theme.of(context);
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 28, 16, 24),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
              child: Column(
                children: [
                  PnHalftone(
                    illustration: 'death_clock',
                    color: PnPalette.of(context).tone(tone),
                    size: 96,
                    icon: Icons.lock_outline,
                  ),
                  const SizedBox(height: 16),
                  Text(message, style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: buttons),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return PnPageList(
      children: [
        PnHero(title: title!, highlight: highlight, tone: tone, lead: message, actions: buttons),
        if (aside != null) ...[
          const SizedBox(height: 32),
          aside!,
        ],
      ],
    );
  }
}
