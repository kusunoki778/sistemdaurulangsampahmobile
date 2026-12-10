import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';

/// Struk kupon reward, pengganti kartu QR (feedback user).
///
/// Kupon kini tampil seperti struk resmi: kop Livora, garis putus,
/// rincian transaksi, kode klaim besar (yang admin cek kecocokannya),
/// dan barcode dekoratif di bawah. Tidak ada lagi QR di sisi user,
/// pemindaian dilakukan admin dari CMS, user hanya menunjukkan kode.
class KuponRewardScreen extends StatefulWidget {
  final int permintaanId;

  const KuponRewardScreen({super.key, required this.permintaanId});

  @override
  State<KuponRewardScreen> createState() => _KuponRewardScreenState();
}

class _KuponRewardScreenState extends State<KuponRewardScreen>
    with WidgetsBindingObserver {
  Map<String, dynamic>? _permintaan;
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _muatKupon();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Status penukaran bisa berubah setelah admin memproses, jadi kupon
    // diambil ulang saat aplikasi kembali aktif.
    if (state == AppLifecycleState.resumed) _muatKupon(diam: true);
  }

  Future<void> _muatKupon({bool diam = false}) async {
    if (!diam) setState(() => _memuat = true);
    try {
      final respons = await ApiClient.get(
        '/permintaan-reward/${widget.permintaanId}',
      );
      if (!mounted) return;
      setState(() {
        _permintaan = (respons['data'] ?? {}) as Map<String, dynamic>;
        _memuat = false;
        _galat = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      // Saat menyegarkan diam-diam, jangan tutup kupon yang sudah tampil.
      if (diam && _permintaan != null) return;
      setState(() {
        _galat = e.message;
        _memuat = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mockup flat: latar hijau hero solid, struk putih di tengahnya.
    return Scaffold(
      backgroundColor: LivoraTheme.hijauHero,
      appBar: AppBar(title: const Text('Struk Kupon')),
      body: _memuat
          ? const Memuat()
          : _galat != null
          ? TampilanGalat(pesan: _galat!, onCobaLagi: _muatKupon)
          : _permintaan == null
          ? const Center(child: Text('Kupon tidak ditemukan'))
          : RefreshIndicator(
              onRefresh: () => _muatKupon(diam: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(18),
                children: [
                  const SizedBox(height: 6),
                  _struk(),
                  const SizedBox(height: 16),
                  _catatanBawah(),
                ],
              ),
            ),
    );
  }

  Widget _struk() {
    final data = _permintaan!;
    final status = data['status'] ?? '';
    final statusLabel = labelStatusReward(status);
    final reward = data['reward'] ?? {};
    final namaReward = reward['nama_reward'] ?? 'Reward';
    final tipeReward = reward['tipe'] ?? 'barang';
    final kodeKlaim = (data['kode_klaim'] ?? '') as String;
    final strukNomor =
        (data['struk_nomor'] ?? '-') as String; // bisa null sebelum selesai

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
        boxShadow: [
          // Bayangan struk di latar gelap (mockup).
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 36,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        children: [
          // ------- Kop struk -------
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
            child: Column(
              children: [
                Text(
                  'LIVORA',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 6,
                    color: LivoraTheme.kertasHijau,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'BANK SAMPAH · KUPON REWARD',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                    color: LivoraTheme.kertasTeksPucat,
                  ),
                ),
              ],
            ),
          ),

          _garisPutus(),

          // ------- Status + rincian -------
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _warnaStatusKertas(status).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: _warnaStatusKertas(status),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _baris('No. Struk', strukNomor.isEmpty ? '-' : strukNomor),
                const SizedBox(height: 8),
                _baris('Reward', namaReward),
                const SizedBox(height: 8),
                _baris('Jenis', tipeReward == 'digital' ? 'Digital' : 'Barang'),
                const SizedBox(height: 8),
                _baris('Koin Ditukar', formatKoin(data['koin_ditukar'] ?? 0)),
                const SizedBox(height: 8),
                _baris('Status Koin', _statusKoin(status, data)),
                const SizedBox(height: 8),
                _baris('Tanggal', formatTanggal(data['created_at'])),
                const SizedBox(height: 8),
                _baris('Berlaku Hingga', formatTanggal(data['expired_at'])),
                if (data['nomor_tujuan_digital'] != null) ...[
                  const SizedBox(height: 8),
                  _baris('No. Tujuan', data['nomor_tujuan_digital']),
                ],
                const SizedBox(height: 18),

                // ------- Kode klaim (yang ditunjukkan ke admin) -------
                Text(
                  'KODE KLAIM',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.5,
                    color: LivoraTheme.kertasTeksPucat,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: LivoraTheme.kertasLatar,
                    borderRadius: BorderRadius.circular(14),
                    // Kotak kode: garis putus dashed ala struk (mockup).
                    border: Border.all(
                      color: LivoraTheme.kertasGaris,
                      width: 1.5,
                      style: BorderStyle.solid,
                    ),
                  ),
                  child: Text(
                    kodeKlaim.isEmpty ? '-' : kodeKlaim,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w900,
                      letterSpacing: 3,
                      color: LivoraTheme.kertasTeks,
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // ------- Barcode dekoratif (garis-garis, bukan QR) -------
                _barcodeDuplikat(),
              ],
            ),
          ),

          _garisPutus(),

          // ------- Kaki struk -------
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: Text(
              'Simpan struk ini. Tunjukkan KODE KLAIM ke petugas\ndi lokasi Livora.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                height: 1.5,
                color: LivoraTheme.kertasTeksSekunder,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Garis putus horizontal ala struk termal.
  Widget _garisPutus() {
    return LayoutBuilder(
      builder: (context, batas) {
        const lebarGaris = 8.0;
        const celah = 6.0;
        final jumlah = (batas.maxWidth / (lebarGaris + celah)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(jumlah, (i) {
            return Container(
              width: lebarGaris,
              height: 1.5,
              margin: const EdgeInsets.symmetric(horizontal: celah / 2),
              color: LivoraTheme.kertasHijauMuda,
            );
          }),
        );
      },
    );
  }

  /// Barcode dekoratif: deret garis hitam dengan lebar bervariasi.
  /// Tidak dipindai, hanya elemen visual struk.
  Widget _barcodeDuplikat() {
    final lebarBaris = const [3, 1, 2, 1, 4, 2, 1, 3, 1, 1, 2, 4, 1, 2, 3, 1];
    return Column(
      children: [
        SizedBox(
          height: 46,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final lebar in lebarBaris) ...[
                Container(
                  width: lebar.toDouble(),
                  color: LivoraTheme.kertasTeks,
                ),
                const SizedBox(width: 3),
              ],
            ],
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            color: LivoraTheme.kertasHijauMuda,
          ),
          child: Text(
            'LIVORA-REWARD · ${widget.permintaanId}',
            style: TextStyle(
              fontSize: 10.5,
              fontFamily: 'monospace',
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
              color: LivoraTheme.kertasHijau,
            ),
          ),
        ),
      ],
    );
  }

  /// Transparansi koin: jelaskan kondisi koin yang lien dengan struk ini.
  String _statusKoin(String status, Map<String, dynamic> data) {
    final ditahan = numDari(data['koin_ditahan']) > 0;
    return switch (status) {
      'siap_diambil' => ditahan ? 'Koin ditahan' : 'Menunggu',
      'diproses' => 'Koin ditahan, pencairan diproses',
      'selesai' => 'Sudah dipotong',
      'gagal' || 'dibatalkan' => 'Koin dikembalikan ke saldo',
      'kedaluwarsa' => 'Koin dikembalikan (kedaluwarsa)',
      _ => 'Menunggu',
    };
  }

  Widget _baris(String label, String nilai) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              color: LivoraTheme.kertasTeksSekunder,
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(
            nilai,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: LivoraTheme.kertasTeks,
            ),
          ),
        ),
      ],
    );
  }

  /// Catatan di bawah struk, kartu hijau tua per mockup flat.
  Widget _catatanBawah() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LivoraTheme.kartuHijauTua,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 18, color: LivoraTheme.teksKartuHijau),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.55,
                  color: LivoraTheme.teksKartuHijau,
                ),
                children: [
                  const TextSpan(
                    text: 'Catatan',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const TextSpan(
                    text:
                        '. Tunjukkan kode ini ke petugas di lokasi Livora. '
                        'Kupon hangus dan koin kembali otomatis jika tidak '
                        'diambil sebelum masa berlaku berakhir.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Warna status khusus kertas putih, tidak ikut tema gelap.
  Color _warnaStatusKertas(String status) {
    return switch (status) {
      'siap_diambil' || 'selesai' => const Color(0xFF15803D),
      'diproses' => const Color(0xFFB45309),
      'ditolak' || 'gagal' || 'dibatalkan' => const Color(0xFFC62828),
      'kedaluwarsa' => const Color(0xFF5C6E60),
      _ => const Color(0xFF94A698),
    };
  }
}
