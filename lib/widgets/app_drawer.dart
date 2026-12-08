import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../modules/module_registry.dart';
import '../screens/home_screen.dart' show moduleIllustrations;
import '../theme/app_theme.dart';
import 'pn/pn_widgets.dart';
import 'brand_lockup.dart';

/// Drawer berisi kelima modul. Beranda dan Akun ada di bottom navigation.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final user = context.watch<ApiClient>().user;

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BrandLockup(height: 60),
                  const SizedBox(height: 12),
                  Text(
                    user == null ? 'Masuk sebagai tamu' : 'Halo, ${user.username}',
                    style: theme.textTheme.bodyMedium?.copyWith(color: palette.muted),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: PnDoubleRule(),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: PnLabel('Fitur'),
            ),
            for (final module in appModules)
              ListTile(
                key: Key('drawer-module-${module.number}'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                leading: PnHalftone(
                  illustration: moduleIllustrations[module.number] ?? 'death_clock',
                  color: palette.tone(module.tone),
                  size: 42,
                  icon: module.icon,
                ),
                title: Text(module.title),
                subtitle: Text(module.owner, maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () {
                  final navigator = Navigator.of(context);
                  navigator.pop(); // tutup drawer dulu
                  navigator.push(module.route());
                },
              ),
          ],
        ),
      ),
    );
  }
}
