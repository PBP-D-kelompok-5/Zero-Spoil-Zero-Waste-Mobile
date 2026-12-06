import 'package:flutter/material.dart';

import '../../../screens/login_screen.dart';

/// Dialog untuk tamu yang menekan aksi yang butuh login (mis. simpan resep).
/// "Masuk" membuka halaman login lalu kembali ke halaman semula.
Future<void> promptLogin(BuildContext context, String message) async {
  final goToLogin = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Masuk dulu'),
      content: Text(message),
      actions: [
        TextButton(
          key: const Key('recipe-login-cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Nanti'),
        ),
        FilledButton(
          key: const Key('recipe-login-confirm'),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Masuk'),
        ),
      ],
    ),
  );
  if (goToLogin != true || !context.mounted) return;
  await Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => const LoginScreen(popOnSuccess: true)),
  );
}
