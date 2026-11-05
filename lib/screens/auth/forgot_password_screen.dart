import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../widgets/ui.dart';

/// Lupa kata sandi: dua langkah.
/// 1) Kirim permintaan reset ke email.
/// 2) Tempel token dari tautan email + kata sandi baru.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKirim = GlobalKey<FormState>();
  final _formReset = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _tokenController = TextEditingController();
  final _sandiController = TextEditingController();
  final _konfirmasiController = TextEditingController();

  bool _langkahReset = false;
  bool _memproses = false;

  @override
  void dispose() {
    _emailController.dispose();
    _tokenController.dispose();
    _sandiController.dispose();
    _konfirmasiController.dispose();
    super.dispose();
  }

  Future<void> _kirimPermintaan() async {
    if (!_formKirim.currentState!.validate()) return;

    setState(() => _memproses = true);
    try {
      final respons = await ApiClient.post('/auth/forgot-password', body: {
        'email': _emailController.text.trim(),
      });
      if (!mounted) return;
      tampilkanSnackbar(
        context,
        respons['message'] ?? 'Tautan reset telah dikirim ke email Anda.',
      );
      setState(() => _langkahReset = true);
    } on ApiException catch (e) {
      if (!mounted) return;
      tampilkanSnackbar(context, e.errorPertama, galat: true);
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  Future<void> _resetSandi() async {
    if (!_formReset.currentState!.validate()) return;

    setState(() => _memproses = true);
    try {
      final respons = await ApiClient.post('/auth/reset-password', body: {
        'email': _emailController.text.trim(),
        'token': _tokenController.text.trim(),
        'password': _sandiController.text,
        'password_confirmation': _konfirmasiController.text,
      });
      if (!mounted) return;
      tampilkanSnackbar(context, respons['message'] ?? 'Kata sandi berhasil diubah.');
      Navigator.popUntil(context, (route) => route.isFirst);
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
      appBar: AppBar(title: const Text('Lupa Kata Sandi')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: _langkahReset ? _formResetSandi() : _formKirimEmail(),
      ),
    );
  }

  Widget _formKirimEmail() {
    return Form(
      key: _formKirim,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.lock_reset_outlined, size: 48, color: LivoraTheme.hijau),
          const SizedBox(height: 16),
          const Text(
            'Masukkan email akunmu',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: LivoraTheme.teks),
          ),
          const SizedBox(height: 8),
          const Text(
            'Kami akan mengirim tautan berisi token untuk mengatur ulang kata sandi.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.5, color: LivoraTheme.teksSekunder, height: 1.5),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email'),
            validator: (nilai) {
              if (nilai == null || nilai.trim().isEmpty) return 'Email wajib diisi';
              if (!nilai.contains('@')) return 'Format email tidak valid';
              return null;
            },
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _memproses ? null : _kirimPermintaan,
            child: _memproses
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : const Text('Kirim Tautan Reset'),
          ),
        ],
      ),
    );
  }

  Widget _formResetSandi() {
    return Form(
      key: _formReset,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Atur ulang kata sandi',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: LivoraTheme.teks),
          ),
          const SizedBox(height: 8),
          const Text(
            'Buka tautan yang dikirim ke email, salin token di dalamnya, lalu tempel di bawah.',
            style: TextStyle(fontSize: 13.5, color: LivoraTheme.teksSekunder, height: 1.5),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _tokenController,
            decoration: const InputDecoration(labelText: 'Token dari Email'),
            validator: (nilai) =>
                (nilai == null || nilai.trim().isEmpty) ? 'Token wajib diisi' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _sandiController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Kata Sandi Baru',
              helperText: 'Minimal 8 karakter',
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
            obscureText: true,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _memproses ? null : _resetSandi(),
            decoration: const InputDecoration(labelText: 'Ulangi Kata Sandi Baru'),
            validator: (nilai) {
              if (nilai != _sandiController.text) return 'Konfirmasi tidak sama';
              return null;
            },
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _memproses ? null : _resetSandi,
            child: _memproses
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : const Text('Simpan Kata Sandi Baru'),
          ),
        ],
      ),
    );
  }
}
