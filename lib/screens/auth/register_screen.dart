import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../widgets/ui.dart';

/// Layar pendaftaran akun member baru.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _teleponController = TextEditingController();
  final _sandiController = TextEditingController();
  final _konfirmasiController = TextEditingController();

  bool _sembunyikanSandi = true;
  bool _memproses = false;
  Map<String, dynamic> _galatField = const {};

  @override
  void dispose() {
    _namaController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _teleponController.dispose();
    _sandiController.dispose();
    _konfirmasiController.dispose();
    super.dispose();
  }

  Future<void> _daftar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _memproses = true;
      _galatField = const {};
    });

    try {
      final respons = await ApiClient.post('/auth/register', body: {
        'name': _namaController.text.trim(),
        'username': _usernameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _teleponController.text.trim(),
        'password': _sandiController.text,
        'password_confirmation': _konfirmasiController.text,
      });

      await ApiClient.setToken(respons['data']['token'] as String);
      if (!mounted) return;
      tampilkanSnackbar(context, respons['message'] ?? 'Pendaftaran berhasil');
      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _galatField = e.errors ?? const {});
      tampilkanSnackbar(context, e.errorPertama, galat: true);
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Akun')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Buat akun Livora',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: LivoraTheme.teks),
              ),
              const SizedBox(height: 4),
              const Text(
                'Setor sampahmu di titik Livora, kumpulkan koin, tukar dengan reward.',
                style: TextStyle(fontSize: 13.5, color: LivoraTheme.teksSekunder, height: 1.5),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _namaController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Nama Lengkap'),
                validator: (nilai) =>
                    (nilai == null || nilai.trim().isEmpty) ? 'Nama wajib diisi' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _usernameController,
                textInputAction: TextInputAction.next,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                decoration: const InputDecoration(
                  labelText: 'Username',
                  helperText: 'Huruf kecil, angka, tanpa spasi',
                ),
                validator: (nilai) {
                  if (nilai == null || nilai.trim().isEmpty) return 'Username wajib diisi';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (nilai) {
                  if (nilai == null || nilai.trim().isEmpty) return 'Email wajib diisi';
                  if (!nilai.contains('@')) return 'Format email tidak valid';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _teleponController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'No. HP (opsional)'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _sandiController,
                obscureText: _sembunyikanSandi,
                textInputAction: TextInputAction.next,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                decoration: InputDecoration(
                  labelText: 'Kata Sandi',
                  helperText: 'Minimal 8 karakter',
                  suffixIcon: IconButton(
                    icon: Icon(
                      _sembunyikanSandi ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    ),
                    onPressed: () => setState(() => _sembunyikanSandi = !_sembunyikanSandi),
                  ),
                ),
                validator: (nilai) {
                  if (nilai == null || nilai.isEmpty) return 'Kata sandi wajib diisi';
                  if (nilai.length < 8) return 'Minimal 8 karakter';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _konfirmasiController,
                obscureText: _sembunyikanSandi,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _memproses ? null : _daftar(),
                decoration: const InputDecoration(labelText: 'Ulangi Kata Sandi'),
                validator: (nilai) {
                  if (nilai != _sandiController.text) return 'Konfirmasi tidak sama';
                  return null;
                },
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _memproses ? null : _daftar,
                child: _memproses
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                      )
                    : const Text('Daftar'),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Sudah punya akun? ',
                    style: TextStyle(fontSize: 13.5, color: LivoraTheme.teksSekunder),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Text(
                      'Masuk',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: LivoraTheme.hijauTua,
                      ),
                    ),
                  ),
                ],
              ),
              // Pesan galat validasi dari server per field (username/email duplikat).
              if (_galatField.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  _galatField.values
                      .map((v) => v is List ? v.first : v)
                      .join('\n'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12.5, color: LivoraTheme.bahaya),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
