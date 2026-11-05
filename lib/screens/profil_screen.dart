import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/sesi.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';

/// Tab Profil: data akun + keluar. Ubah profil/sandi menyusul di Fase F.
class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  Map<String, dynamic>? _user;
  bool _memuat = true;
  bool _sedangKeluar = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muatUlang();
  }

  Future<void> _muatUlang() async {
    setState(() {
      _memuat = _user == null;
      _galat = null;
    });

    try {
      final respons = await ApiClient.get('/auth/me');
      if (!mounted) return;
      setState(() {
        _user = (respons['data']?['user'] ?? const {}) as Map<String, dynamic>;
        _memuat = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isAuthError) {
        await paksaLogout(context);
        return;
      }
      setState(() {
        _galat = e.message;
        _memuat = false;
      });
    }
  }

  Future<void> _keluar() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu perlu masuk lagi untuk melanjutkan menggunakan Livora.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: LivoraTheme.bahaya),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (yakin != true || !mounted) return;

    setState(() => _sedangKeluar = true);
    try {
      await ApiClient.post('/auth/logout');
    } catch (_) {
      // Token mungkin sudah mati - tetap lanjut keluar secara lokal.
    }
    if (!mounted) return;
    await paksaLogout(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: _memuat
          ? const Memuat()
          : _galat != null
              ? TampilanGalat(pesan: _galat!, onCobaLagi: _muatUlang)
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _kartuProfil(),
                    const SizedBox(height: 16),
                    _menu(),
                  ],
                ),
    );
  }

  Widget _kartuProfil() {
    final nama = (_user?['name'] ?? 'Member') as String;
    final username = (_user?['username'] ?? '-') as String;
    final email = (_user?['email'] ?? '-') as String;
    final telepon = (_user?['phone'] ?? '') as String;
    const inisial = 'L';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: LivoraTheme.hijau,
                borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
              ),
              child: Text(
                nama.isNotEmpty ? nama[0].toUpperCase() : inisial,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nama,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: LivoraTheme.teks,
                    ),
                  ),
                  Text(
                    '@$username',
                    style: const TextStyle(fontSize: 13, color: LivoraTheme.hijauTua),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    email,
                    style: const TextStyle(fontSize: 12.5, color: LivoraTheme.teksSekunder),
                  ),
                  if (telepon.isNotEmpty)
                    Text(
                      telepon,
                      style: const TextStyle(fontSize: 12.5, color: LivoraTheme.teksSekunder),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menu() {
    return Card(
      child: Column(
        children: [
          _itemMenu(
            Icons.edit_outlined,
            'Ubah Data Diri',
            'Segera hadir',
            () {},
            nonaktif: true,
          ),
          const Divider(indent: 56),
          _itemMenu(
            Icons.lock_outline,
            'Ubah Kata Sandi',
            'Segera hadir',
            () {},
            nonaktif: true,
          ),
          const Divider(indent: 56),
          _itemMenuKeluar(),
        ],
      ),
    );
  }

  Widget _itemMenu(
    IconData ikon,
    String judul,
    String keterangan,
    VoidCallback onTap, {
    bool nonaktif = false,
  }) {
    return ListTile(
      leading: Icon(ikon, color: nonaktif ? LivoraTheme.teksPucat : LivoraTheme.hijauTua),
      title: Text(
        judul,
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: nonaktif ? LivoraTheme.teksPucat : LivoraTheme.teks,
        ),
      ),
      subtitle: Text(
        keterangan,
        style: const TextStyle(fontSize: 12, color: LivoraTheme.teksPucat),
      ),
      trailing: const Icon(Icons.chevron_right, color: LivoraTheme.teksPucat),
      onTap: nonaktif ? null : onTap,
    );
  }

  Widget _itemMenuKeluar() {
    return ListTile(
      leading: const Icon(Icons.logout, color: LivoraTheme.bahaya),
      title: const Text(
        'Keluar',
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: LivoraTheme.bahaya,
        ),
      ),
      trailing: _sedangKeluar
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.chevron_right, color: LivoraTheme.teksPucat),
      onTap: _sedangKeluar ? null : _keluar,
    );
  }
}
