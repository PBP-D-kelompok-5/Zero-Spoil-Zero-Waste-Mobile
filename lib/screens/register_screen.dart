import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/pn/pn_page.dart';
import '../widgets/pn/pn_widgets.dart';

/// Daftar akun lewat `POST /api/auth/register/`. Jika berhasil, kembali ke
/// halaman login dengan membawa username yang baru dibuat.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password1 = TextEditingController();
  final _password2 = TextEditingController();
  bool _loading = false;
  ApiException? _error;

  @override
  void dispose() {
    _username.dispose();
    _password1.dispose();
    _password2.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final message = await context.read<ApiClient>().register(
            _username.text.trim(),
            _password1.text,
            _password2.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      Navigator.of(context).pop(_username.text.trim());
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _required(String? value, String label) =>
      (value == null || value.isEmpty) ? '$label wajib diisi.' : null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final error = _error;
    // Pesan umum hanya ditampilkan jika tidak ada error yang bisa ditaruh di field.
    final generalError = error != null &&
            error.fieldError('username') == null &&
            error.fieldError('password1') == null &&
            error.fieldError('password2') == null
        ? error.message
        : null;

    final palette = PnPalette.of(context);
    return PnScaffold(
      body: PnPageList(
        footer: false,
        padding: const EdgeInsets.fromLTRB(16, 40, 16, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(PnAssets.icon, width: 52, height: 52),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('Jadi Necromancer', textAlign: TextAlign.center, style: PnType.heading(context)),
                  const SizedBox(height: 10),
                  Text(
                    'Buat akun untuk menyimpan inventaris, resep, dan riwayat limbahmu.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: palette.muted),
                  ),
                  const SizedBox(height: 28),
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (generalError != null) ...[
                              PnAlert(tone: PnTone.blood, message: generalError),
                              const SizedBox(height: 20),
                            ],
                    TextFormField(
                      key: const Key('register-username'),
                      controller: _username,
                      decoration: InputDecoration(
                        labelText: 'Username',
                        errorText: error?.fieldError('username'),
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (value) => _required(value?.trim(), 'Username'),
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      key: const Key('register-password1'),
                      controller: _password1,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        errorText: error?.fieldError('password1'),
                        errorMaxLines: 3,
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (value) => _required(value, 'Password'),
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      key: const Key('register-password2'),
                      controller: _password2,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Ulangi password',
                        errorText: error?.fieldError('password2'),
                        errorMaxLines: 3,
                      ),
                      onFieldSubmitted: (_) => _submit(),
                      validator: (value) => _required(value, 'Konfirmasi password'),
                    ),
                            const SizedBox(height: 22),
                            FilledButton(
                              key: const Key('register-submit'),
                              onPressed: _loading ? null : _submit,
                              child: _loading
                                  ? const SizedBox.square(
                                      dimension: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Text('Buat akun'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Sudah punya akun?', style: theme.textTheme.bodySmall?.copyWith(color: palette.muted)),
                      TextButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        child: const Text('Masuk'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
