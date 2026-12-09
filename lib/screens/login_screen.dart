import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/pn/pn_page.dart';
import '../widgets/pn/pn_widgets.dart';
import 'home_shell.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  /// [popOnSuccess]: dibuka dari halaman lain (mis. tombol "Masuk" di modul),
  /// jadi setelah login cukup kembali ke halaman itu.
  const LoginScreen({super.key, this.popOnSuccess = false});

  final bool popOnSuccess;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await context
          .read<ApiClient>()
          .login(_username.text.trim(), _password.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Selamat datang kembali, ${user.username}!')),
      );
      if (widget.popOnSuccess) {
        Navigator.of(context).pop();
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => const HomeShell()),
          (_) => false,
        );
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _continueAsGuest() {
    if (widget.popOnSuccess) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const HomeShell()),
    );
  }

  Future<void> _openRegister() async {
    final username = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
    if (username != null && mounted) {
      _username.text = username;
      _password.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    return PnScaffold(
      body: PnPageList(
        footer: false,
        padding: const EdgeInsets.fromLTRB(16, 40, 16, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: ClipRRect(
                        key: const Key('login-logo'),
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(PnAssets.icon, width: 52, height: 52),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text('Selamat datang kembali', textAlign: TextAlign.center, style: PnType.heading(context)),
                    const SizedBox(height: 10),
                    Text(
                      'Masuk untuk membuka inventaris dan riwayatmu.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(color: palette.muted),
                    ),
                    const SizedBox(height: 28),
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_error != null) ...[
                              PnAlert(
                                tone: PnTone.blood,
                                child: Text(_error!, key: const Key('login-error')),
                              ),
                              const SizedBox(height: 20),
                            ],
                            TextFormField(
                              key: const Key('login-username'),
                              controller: _username,
                              decoration: const InputDecoration(labelText: 'Username'),
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.username],
                              validator: (value) => (value == null || value.trim().isEmpty)
                                  ? 'Username wajib diisi.'
                                  : null,
                            ),
                            const SizedBox(height: 18),
                            TextFormField(
                              key: const Key('login-password'),
                              controller: _password,
                              obscureText: _obscure,
                              decoration: InputDecoration(
                                labelText: 'Password',
                                suffixIcon: IconButton(
                                  tooltip: _obscure ? 'Tampilkan password' : 'Sembunyikan password',
                                  icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                                  onPressed: () => setState(() => _obscure = !_obscure),
                                ),
                              ),
                              autofillHints: const [AutofillHints.password],
                              onFieldSubmitted: (_) => _submit(),
                              validator: (value) => (value == null || value.isEmpty)
                                  ? 'Password wajib diisi.'
                                  : null,
                            ),
                            const SizedBox(height: 22),
                            FilledButton(
                              key: const Key('login-submit'),
                              onPressed: _loading ? null : _submit,
                              child: _loading
                                  ? const SizedBox.square(
                                      dimension: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Text('Masuk'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('Belum punya akun?', style: theme.textTheme.bodySmall?.copyWith(color: palette.muted)),
                        TextButton(
                          key: const Key('login-register'),
                          onPressed: _loading ? null : _openRegister,
                          child: const Text('Daftar sekarang'),
                        ),
                      ],
                    ),
                    if (!widget.popOnSuccess)
                      Center(
                        child: OutlinedButton(
                          key: const Key('login-guest'),
                          onPressed: _loading ? null : _continueAsGuest,
                          child: const Text('Lanjut sebagai tamu'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
