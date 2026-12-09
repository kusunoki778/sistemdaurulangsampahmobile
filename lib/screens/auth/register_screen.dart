import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/google_auth.dart';
import '../../core/theme.dart';
import '../../widgets/ui.dart';
import '../../widgets/ui_sukses.dart';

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
  bool _memprosesGoogle = false;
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
      final respons = await ApiClient.post(
        '/auth/register',
        body: {
          'name': _namaController.text.trim(),
          'username': _usernameController.text.trim(),
          'email': _emailController.text.trim(),
          'phone': _teleponController.text.trim(),
          'password': _sandiController.text,
          'password_confirmation': _konfirmasiController.text,
        },
      );

      await ApiClient.setToken(respons['data']['token'] as String);
      if (!mounted) return;
      hapticSukses();
      tampilkanSnackbar(context, respons['message'] ?? 'Pendaftaran berhasil');
      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _galatField = e.errors ?? const {});
      hapticGagal();
      tampilkanSnackbar(context, e.errorPertama, galat: true);
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  /// Daftar sekaligus masuk dengan Google.
  /// Backend /auth/google membuat akun otomatis bila email belum terdaftar,
  /// jadi satu langkah ini sudah cukup untuk jadi member Livora.
  Future<void> _daftarGoogle() async {
    setState(() => _memprosesGoogle = true);

    try {
      final idToken = await GoogleAuthService.ambilIdToken();

      if (idToken == null || !mounted) {
        setState(() => _memprosesGoogle = false);
        return;
      }

      final respons = await ApiClient.post(
        '/auth/google',
        body: {'id_token': idToken},
      );

      final user = respons['data']?['user'] as Map<String, dynamic>?;

      if (user?['role'] == 'admin') {
        await ApiClient.setToken(null);
        if (!mounted) return;
        setState(() => _memprosesGoogle = false);
        hapticGagal();
        tampilkanSnackbar(
          context,
          'Akun admin hanya untuk CMS web. Gunakan akun member.',
          galat: true,
        );
        return;
      }

      await ApiClient.setToken(respons['data']['token'] as String);
      if (!mounted) return;
      hapticSukses();
      tampilkanSnackbar(
        context,
        'Akun Google terhubung. Kamu sudah jadi member Livora.',
      );
      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _memprosesGoogle = false);
      hapticGagal();
      tampilkanSnackbar(context, e.errorPertama, galat: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _memprosesGoogle = false);
      hapticGagal();
      tampilkanSnackbar(
        context,
        'Daftar dengan Google gagal. Coba lagi atau isi formulir di bawah.',
        galat: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LivoraTheme.latar,
      appBar: AppBar(title: const Text('Daftar Akun')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: LivoraTheme.hijauMuda,
                    borderRadius: BorderRadius.circular(
                      LivoraTheme.radiusSedang,
                    ),
                    border: Border.all(
                      color: LivoraTheme.hijau.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Icon(
                    Icons.recycling,
                    color: LivoraTheme.hijau,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Buat akun Livora',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: LivoraTheme.teks,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Setor sampahmu di titik Livora, kumpulkan koin, tukar reward.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: LivoraTheme.teksSekunder,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: LivoraTheme.permukaan,
                borderRadius: BorderRadius.circular(LivoraTheme.radiusXl),
                border: Border.all(color: LivoraTheme.garis),
                boxShadow: LivoraTheme.bayanganKartu(),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
              TextFormField(
                controller: _namaController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Nama Lengkap'),
                validator: (nilai) => (nilai == null || nilai.trim().isEmpty)
                    ? 'Nama wajib diisi'
                    : null,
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
                  if (nilai == null || nilai.trim().isEmpty) {
                    return 'Username wajib diisi';
                  }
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
                  if (nilai == null || nilai.trim().isEmpty) {
                    return 'Email wajib diisi';
                  }
                  if (!nilai.contains('@')) return 'Format email tidak valid';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _teleponController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'No. HP (opsional)',
                ),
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
                      _sembunyikanSandi
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _sembunyikanSandi = !_sembunyikanSandi),
                  ),
                ),
                validator: (nilai) {
                  if (nilai == null || nilai.isEmpty) {
                    return 'Kata sandi wajib diisi';
                  }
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
                decoration: const InputDecoration(
                  labelText: 'Ulangi Kata Sandi',
                ),
                validator: (nilai) {
                  if (nilai != _sandiController.text) {
                    return 'Konfirmasi tidak sama';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              FilledButton(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                onPressed: _memproses ? null : _daftar,
                child: _memproses
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Daftar',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
              ),
              const SizedBox(height: 20),

              // Daftar sekaligus masuk dengan Google. Backend membuat akun
              // otomatis bila email Google belum terdaftar.
              Row(
                children: [
                  Expanded(child: Divider(color: LivoraTheme.garis)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      'atau',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: LivoraTheme.teksSekunder,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: LivoraTheme.garis)),
                ],
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: LivoraTheme.permukaan,
                  side: BorderSide(color: LivoraTheme.garis),
                  foregroundColor: LivoraTheme.teks,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: (_memproses || _memprosesGoogle)
                    ? null
                    : _daftarGoogle,
                icon: _memprosesGoogle
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      )
                    : const Icon(Icons.g_mobiledata, size: 24),
                label: Text(
                  _memprosesGoogle
                      ? 'Menyambungkan...'
                      : 'Daftar dengan Google',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              // Pesan galat validasi dari server per field (username/email duplikat).
              if (_galatField.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  _galatField.values
                      .map((v) => v is List ? v.first : v)
                      .join('\n'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: LivoraTheme.bahaya,
                  ),
                ),
              ],
            ],
          ),
        ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Sudah punya akun? ',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: LivoraTheme.teksSekunder,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Text(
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
          ],
        ),
      ),
    );
  }
}
