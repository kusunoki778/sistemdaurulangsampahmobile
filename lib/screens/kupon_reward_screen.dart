import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';

/// Layar menampilkan kartu kupon reward dengan QR code.
/// User bisa memindai QR ini di titik pengambilan Livora.
class KuponRewardScreen extends StatefulWidget {
  final int permintaanId;

  const KuponRewardScreen({super.key, required this.permintaanId});

  @override
  State<KuponRewardScreen> createState() => _KuponRewardScreenState();
}

class _KuponRewardScreenState extends State<KuponRewardScreen> {
  Map<String, dynamic>? _permintaan;
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muatKupon();
  }

  Future<void> _muatKupon() async {
    setState(() => _memuat = true);
    try {
      final respons = await ApiClient.get('/permintaan-reward/${widget.permintaanId}');
      if (!mounted) return;
      setState(() {
        _permintaan = (respons['data'] ?? {}) as Map<String, dynamic>;
        _memuat = false;
        _galat = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = e.message;
        _memuat = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kupon Reward')),
      body: _memuat
          ? const Memuat()
          : _galat != null
              ? TampilanGalat(pesan: _galat!, onCobaLagi: _muatKupon)
              : _permintaan == null
                  ? const Center(child: Text('Kupon tidak ditemukan'))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const SizedBox(height: 12),
                          _kartuKupon(),
                          const SizedBox(height: 20),
                          _infoPengambilan(),
                        ],
                      ),
                    ),
    );
  }

  Widget _kartuKupon() {
    final status = _permintaan!['status'] ?? '';
    final statusLabel = labelStatusReward(status);
    final reward = _permintaan!['reward'] ?? {};
    final namaReward = reward['nama'] ?? 'Reward';
    final kodeTeks = 'LIVORA-REWARD:${_permintaan!['id']}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Status badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _statusWarna(status).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                statusLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _statusWarna(status),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Nama reward
            Text(
              namaReward,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: LivoraTheme.teks,
              ),
            ),
            const SizedBox(height: 20),
            // QR code
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
                border: Border.all(color: LivoraTheme.hijauMuda, width: 2),
              ),
              child: QrImageView(
                data: kodeTeks,
                version: QrVersions.auto,
                size: 200,
                gapless: false,
              ),
            ),
            const SizedBox(height: 16),
            // Kode teks (fallback)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: LivoraTheme.hijauMuda,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                kodeTeks,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w700,
                  color: LivoraTheme.hijauTua,
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Instruksi
            const Text(
              'Tunjukkan QR atau kode ini di titik pengambilan Livora',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                color: LivoraTheme.teksPucat,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoPengambilan() {
    final expiredAt = _permintaan!['expired_at'];
    final createdAt = _permintaan!['created_at'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Informasi Pengambilan',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: LivoraTheme.teks,
              ),
            ),
            const SizedBox(height: 12),
            _itemInfo('Tanggal Ditukar', formatTanggal(createdAt)),
            const SizedBox(height: 8),
            _itemInfo('Berlaku Hingga', formatTanggal(expiredAt)),
            const SizedBox(height: 8),
            _itemInfo('Koin Ditukar', formatKoin(_permintaan!['koin_ditukar'] ?? 0)),
          ],
        ),
      ),
    );
  }

  Widget _itemInfo(String label, String nilai) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            color: LivoraTheme.teksSekunder,
          ),
        ),
        Text(
          nilai,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: LivoraTheme.teks,
          ),
        ),
      ],
    );
  }

  Color _statusWarna(String status) {
    return switch (status) {
      'siap_diambil' => LivoraTheme.hijau,
      'selesai' => LivoraTheme.hijau,
      'diproses' => Colors.orange,
      'ditolak' || 'gagal' || 'dibatalkan' => LivoraTheme.bahaya,
      'kedaluwarsa' => LivoraTheme.teksSekunder,
      _ => LivoraTheme.teksPucat,
    };
  }
}
