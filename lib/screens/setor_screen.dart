import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/sesi.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import 'konfirmasi_setor_screen.dart';
import 'scan_setor_screen.dart';

/// Tab Setor: tombol pindai QR, input token manual, dan riwayat transaksi.
class SetorScreen extends StatefulWidget {
  const SetorScreen({super.key});

  @override
  State<SetorScreen> createState() => _SetorScreenState();
}

class _SetorScreenState extends State<SetorScreen> {
  List<dynamic> _transaksi = const [];
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muatUlang();
  }

  Future<void> _muatUlang() async {
    setState(() {
      _memuat = _transaksi.isEmpty;
      _galat = null;
    });

    try {
      final respons = await ApiClient.get('/transaksi-setor');
      if (!mounted) return;
      setState(() {
        _transaksi = (respons['data']?['data'] ?? const []) as List<dynamic>;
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

  Future<void> _inputTokenManual() async {
    final token = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('Input Kode Manual'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Masukkan kode dari QR jika kamera tidak bisa dipakai. '
                'Kode berformat LIVORA-SETOR:xxxx.',
                style: TextStyle(fontSize: 13.5),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Kode QR',
                  hintText: 'LIVORA-SETOR:...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Lanjut'),
            ),
          ],
        );
      },
    );

    if (token == null || token.isEmpty || !mounted) return;

    // Terima payload penuh atau token mentah.
    final tokenBersih = token.replaceFirst('LIVORA-SETOR:', '').trim();
    if (tokenBersih.isEmpty) {
      tampilkanSnackbar(context, 'Kode tidak valid.', galat: true);
      return;
    }

    final hasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => KonfirmasiSetorScreen(token: tokenBersih)),
    );

    if (hasil == true) _muatUlang();
  }

  Future<void> _bukaPemindai() async {
    final hasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ScanSetorScreen()),
    );

    if (hasil == true) _muatUlang();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Setor Sampah')),
      body: _memuat
          ? const Memuat()
          : _galat != null
              ? TampilanGalat(pesan: _galat!, onCobaLagi: _muatUlang)
              : RefreshIndicator(
                  onRefresh: _muatUlang,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _kartuAjakan(),
                      const SizedBox(height: 16),
                      Text(
                        'Riwayat Setor',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: LivoraTheme.teks,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_transaksi.isEmpty)
                        const TampilanKosong(
                          ikon: Icons.receipt_long_outlined,
                          pesan: 'Belum ada transaksi setor. Pindai QR di titik Livora untuk memulai.',
                        )
                      else
                        ..._transaksi.map(_kartuTransaksi),
                    ],
                  ),
                ),
    );
  }

  Widget _kartuAjakan() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: LivoraTheme.hijau,
        borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Setor langsung di titik Livora',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Admin menimbang sampahmu lalu menerbitkan QR. Pindai QR, periksa nominal, '
            'konfirmasi, dan koin langsung cair.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _bukaPemindai,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: LivoraTheme.hijauTua,
                  ),
                  icon: const Icon(Icons.qr_code_scanner, size: 20),
                  label: const Text('Pindai QR'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _inputTokenManual,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.7)),
                  ),
                  icon: const Icon(Icons.keyboard, size: 20),
                  label: const Text('Input Kode'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kartuTransaksi(dynamic item) {
    final t = item as Map<String, dynamic>;
    final details = (t['details'] ?? const []) as List<dynamic>;
    final status = (t['status'] ?? '-') as String;
    final totalKoin = (t['total_koin'] ?? 0) as num;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    formatTanggalWaktu(t['created_at'] as String?),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: LivoraTheme.teks,
                    ),
                  ),
                ),
                ChipStatus(
                  label: labelStatusSetor(status),
                  warna: warnaStatus(status),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (details.isEmpty)
              const Text(
                'Tidak ada rincian jenis sampah.',
                style: TextStyle(fontSize: 12.5, color: LivoraTheme.teksSekunder),
              )
            else
              ...details.map((d) {
                final detail = d as Map<String, dynamic>;
                final jenis = (detail['jenis_sampah'] ?? const {}) as Map<String, dynamic>;
                final berat = (detail['berat'] ?? 0) as num;
                final subtotal = (detail['subtotal_koin'] ?? 0) as num;
                final satuan = (jenis['satuan'] ?? 'kg') as String;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          (jenis['nama_jenis'] ?? 'Sampah') as String,
                          style: const TextStyle(fontSize: 13, color: LivoraTheme.teks),
                        ),
                      ),
                      Text(
                        '${formatBerat(berat).replaceAll(' kg', '')} $satuan',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: LivoraTheme.teksSekunder,
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 86,
                        child: Text(
                          '+${formatKoin(subtotal)}',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: LivoraTheme.hijauTua,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Koin',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: LivoraTheme.teks,
                  ),
                ),
                Text(
                  '+${formatKoin(totalKoin)} koin',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: LivoraTheme.hijauTua,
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
