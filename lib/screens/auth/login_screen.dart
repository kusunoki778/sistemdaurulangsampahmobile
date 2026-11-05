import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../widgets/ui.dart';

/// Layar masuk: field "login" menerima username atau email.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _loginController = TextEditingController();
  final _sandiController = TextEditingController();

  bool _sembunyikanSandi = true;
  bool _memproses = false;

  @override
  void dispose() {
    _loginController.dispose();
    _sandiController.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _memproses = true);
    try {
      final respons = await ApiClient.post('/auth/login', body: {
        'login': _loginController.text.trim(),
        'password': _sandiController.text,
      });

      final user = respons['data']?['user'] as Map<String, dynamic>?;
      if (user?['role'] == 'admin') {
        await ApiClient.setToken(null);
        if (!mounted) return;
        tampilkanSnackbar(
          context,
          'Akun admin hanya untuk CMS web. Gunakan akun member.',
          galat: true,
        );
        return;
      }

      await ApiClient.setToken(respons['data']['token'] as String);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
    } on ApiException catch (e) {
      if (!mounted) return;
      tampilkanSnackbar(context, e.errorPertama, galat: true);
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LivoraTheme.hijau,
      body: SafeArea(
        child: Column(
          children: [
            // Branding header.
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
                    ),
                    child: const Icon(Icons.recycling, color: LivoraTheme.hijau, size: 34),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Livora',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Bank sampah digital - setor langsung di titik Livora',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),

            // Form.
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: LivoraTheme.latar,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(LivoraTheme.radiusBesar),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Selamat Datang',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: LivoraTheme.teks,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Masuk untuk melanjutkan ke akunmu.',
                          style: TextStyle(fontSize: 13.5, color: LivoraTheme.teksSekunder),
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _loginController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Username atau Email',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (nilai) =>
                              (nilai == null || nilai.trim().isEmpty) ? 'Wajib diisi' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _sandiController,
                          obscureText: _sembunyikanSandi,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _memproses ? null : _masuk(),
                          decoration: InputDecoration(
                            labelText: 'Kata Sandi',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _sembunyikanSandi ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                              ),
                              onPressed: () => setState(() => _sembunyikanSandi = !_sembunyikanSandi),
                            ),
                          ),
                          validator: (nilai) =>
                              (nilai == null || nilai.isEmpty) ? 'Wajib diisi' : null,
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => Navigator.pushNamed(context, '/lupa-sandi'),
                            child: const Text('Lupa kata sandi?'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        FilledButton(
                          onPressed: _memproses ? null : _masuk,
                          child: _memproses
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Masuk'),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Belum punya akun? ',
                              style: TextStyle(fontSize: 13.5, color: LivoraTheme.teksSekunder),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.pushNamed(context, '/daftar'),
                              child: const Text(
                                'Daftar sekarang',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: LivoraTheme.hijauTua,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
