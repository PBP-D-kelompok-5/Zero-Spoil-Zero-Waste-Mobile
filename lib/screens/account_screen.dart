import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/pn/pn_page.dart';
import '../widgets/pn/pn_widgets.dart';
import 'login_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final api = context.read<ApiClient>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await api.logout();
      messenger.showSnackBar(
        const SnackBar(content: Text('Kamu sudah keluar. Sampai jumpa lagi!')),
      );
    } on ApiException catch (e) {
      // Session lokal tetap dihapus oleh ApiClient walaupun server gagal dihubungi.
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final api = context.watch<ApiClient>();
    final user = api.user;

    final palette = PnPalette.of(context);
    return PnScaffold(
      body: PnPageList(
      children: [
        const PnHero(title: 'Akun & server', highlight: 'server', tone: PnTone.hex),
        const SizedBox(height: 24),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _Avatar(name: user?.username, palette: palette),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user?.username ?? 'Tamu', style: theme.textTheme.headlineSmall),
                      const SizedBox(height: 4),
                      Text(
                        user == null ? 'Belum masuk' : 'Masuk dengan akun situs web',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (user == null)
          FilledButton(
            key: const Key('account-login'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const LoginScreen(popOnSuccess: true),
              ),
            ),
            child: const Text('Masuk atau daftar'),
          )
        else
          OutlinedButton.icon(
            key: const Key('account-logout'),
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout),
            label: const Text('Keluar'),
          ),
        const SizedBox(height: 24),
        const PnLabel('Server'),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: SelectableText(api.baseUrl, style: AppTheme.mono(context).copyWith(fontSize: 12)),
          ),
        ),
      ],
      ),
    );
  }
}

/// Avatar kotak bergaris hex (`.pn-avatar`); tamu memakai ikon orang.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.palette});

  final String? name;
  final PnPalette palette;

  @override
  Widget build(BuildContext context) {
    final guest = name == null || name!.isEmpty;
    final color = guest ? palette.muted : palette.hex;
    return Container(
      width: 60,
      height: 60,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: guest ? palette.raised : palette.hex.withValues(alpha: 0.13),
        border: Border.all(color: guest ? palette.line : palette.hex, width: 1.5),
        borderRadius: BorderRadius.circular(4),
        boxShadow: [BoxShadow(color: palette.shadow, offset: const Offset(3, 3))],
      ),
      child: guest
          ? Icon(Icons.person_outline, color: color, size: 30)
          : Text(
              name!.substring(0, 1).toUpperCase(),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: color),
            ),
    );
  }
}
