import 'package:flutter/material.dart';
import 'package:screenshot/screenshot.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';

/// Layar struk transaksi (reward/top-up) dengan fitur unduh gambar.
class StrikScreen extends StatefulWidget {
  final String tipe; // 'reward' atau 'topup'
  final int id;

  const StrikScreen({super.key, required this.tipe, required this.id});

  @override
  State<StrikScreen> createState() => _StrikScreenState();
}

class _StrikScreenState extends State<StrikScreen> {
  final ScreenshotController _screenshotController = ScreenshotController();

  Map<String, dynamic>? _struk;
  bool _memuat = true;
  bool _mengunduh = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muatStruk();
  }

  Future<void> _muatStruk() async {
    setState(() => _memuat = true);
    try {
      final path = widget.tipe == 'reward'
          ? '/permintaan-reward/${widget.id}/struk'
          : '/top-up/${widget.id}/struk';

      final respons = await ApiClient.get(path);
      if (!mounted) return;

      setState(() {
        _struk = (respons['data'] ?? {}) as Map<String, dynamic>;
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

  Future<void> _unduhGambar() async {
    setState(() => _mengunduh = true);

    try {
      final gambar = await _screenshotController.capture();
      if (gambar == null) {
        throw Exception('Gagal membuat screenshot');
      }

      // TODO: Simpan ke galeri (perlu izin akses file)
      // Untuk sekarang hanya tampilkan preview
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Struk siap untuk diunduh'),
            backgroundColor: Color(0xff16a34a),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal membuat unduhan: $e'),
            backgroundColor: LivoraTheme.bahaya,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _mengunduh = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.tipe == 'reward' ? 'Struk Reward' : 'Struk Top Up'),
        actions: [
          if (!_memuat && _galat == null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Center(
                child: _mengunduh
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : IconButton(
                        icon: const Icon(Icons.download),
                        onPressed: _unduhGambar,
                        tooltip: 'Unduh gambar',
                      ),
              ),
            ),
        ],
      ),
      body: _memuat
          ? const Memuat()
          : _galat != null
              ? TampilanGalat(pesan: _galat!, onCobaLagi: _muatStruk)
              : _struk == null
                  ? const Center(child: Text('Struk tidak ditemukan'))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: Screenshot(
                        controller: _screenshotController,
                        child: _buildStrikContent(),
                      ),
                    ),
    );
  }

  Widget _buildStrikContent() {
    final judul = _struk!['judul'] ?? 'Struk';
    final status = _struk!['status'] ?? '';
    final tanggal = _struk!['tanggal'];
    final simulasi = _struk!['simulasi'] ?? false;
    final member = _struk!['member'] ?? {};

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: LivoraTheme.hijau,
              borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
            ),
            child: Column(
              children: [
                const Icon(Icons.receipt, color: Colors.white, size: 32),
                const SizedBox(height: 8),
                Text(
                  judul,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Status
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _statusColor(status).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              _labelStatus(status),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _statusColor(status),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Member
          _itemStruk('Nama Member', member['nama'] ?? '-'),
          _itemStruk('Username', '@${member['username'] ?? '-'}'),
          const Divider(height: 24),

          // Detail transaksi
          _kontenDetail(),
          const Divider(height: 24),

          // Tanggal
          _itemStruk('Tanggal & Waktu', formatTanggalWaktu(tanggal)),

          if (simulasi) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(LivoraTheme.radiusKecil),
              ),
              child: const Text(
                'Struk ini adalah simulasi. Tidak ada transaksi uang nyata.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  color: Colors.orange,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],

          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 8),
          const Text(
            'Livora - Bank Sampah Digital',
            style: TextStyle(
              fontSize: 10.5,
              color: LivoraTheme.teksPucat,
            ),
          ),
        ],
      ),
    );
  }

  Widget _kontenDetail() {
    final jenis = _struk!['jenis'] ?? '';

    if (jenis == 'top_up') {
      return Column(
        children: [
          _itemStruk('Nominal', formatRupiah(_struk!['nominal_rupiah'] ?? 0)),
          _itemStruk('Kurs', formatRupiah(_struk!['kurs_rupiah'] ?? 0)),
          _itemStruk('Koin Diterima', formatKoin(_struk!['koin_diterima'] ?? 0)),
          _itemStruk('Metode', _struk!['metode_pembayaran'] ?? 'Midtrans'),
          _itemStruk('Nomor', _struk!['nomor_struk'] ?? '-'),
        ],
      );
    }

    // Reward
    return Column(
      children: [
        _itemStruk('Reward', _struk!['nama_reward'] ?? '-'),
        _itemStruk('Koin Ditukar', formatKoin(_struk!['koin_ditukar'] ?? 0)),
        _itemStruk('Tipe', _struk!['tipe_reward'] == 'barang' ? 'Hadiah Fisik' : 'Digital'),
        if (_struk!['nomor_penerima'] != null)
          _itemStruk('Nomor Penerima', _struk!['nomor_penerima']),
        _itemStruk('Nomor', _struk!['nomor_struk'] ?? '-'),
      ],
    );
  }

  Widget _itemStruk(String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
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
            textAlign: TextAlign.right,
          ),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    return switch (status) {
      'paid' || 'selesai' => LivoraTheme.hijau,
      'pending' || 'diproses' => Colors.orange,
      'failed' || 'ditolak' || 'gagal' => LivoraTheme.bahaya,
      _ => LivoraTheme.teksSekunder,
    };
  }

  String _labelStatus(String status) {
    return switch (status) {
      'paid' => 'Berhasil',
      'selesai' => 'Selesai',
      'pending' => 'Menunggu',
      'diproses' => 'Diproses',
      'failed' => 'Gagal',
      'ditolak' => 'Ditolak',
      'gagal' => 'Gagal',
      _ => status,
    };
  }
}
