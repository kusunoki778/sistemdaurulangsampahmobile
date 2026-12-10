import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';

/// Struk setoran sampah, tap kartu riwayat setor untuk membukanya.
///
/// Gaya sama dengan struk kupon reward: kop Livora, garis putus termal,
/// rincian per jenis sampah (kg/liter/pcs), total koin, dan barcode
/// dekoratif. Berbeda dari kupon: tidak ada kode klaim, yang ditonjolkan
/// adalah kode transaksi setor.
class StrukSetorScreen extends StatefulWidget {
  final int transaksiId;

  const StrukSetorScreen({super.key, required this.transaksiId});

  @override
  State<StrukSetorScreen> createState() => _StrukSetorScreenState();
}

class _StrukSetorScreenState extends State<StrukSetorScreen>
    with WidgetsBindingObserver {
  Map<String, dynamic>? _transaksi;
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _muatStruk();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Kembali dari background: status bisa saja sudah berubah.
    if (state == AppLifecycleState.resumed) _muatStruk(diam: true);
  }

  Future<void> _muatStruk({bool diam = false}) async {
    if (!diam) setState(() => _memuat = true);
    try {
      final respons = await ApiClient.get(
        '/transaksi-setor/${widget.transaksiId}',
      );
      if (!mounted) return;
      setState(() {
        _transaksi = (respons['data'] ?? {}) as Map<String, dynamic>;
        _memuat = false;
        _galat = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      // Saat menyegarkan diam-diam, jangan tutup struk yang sudah tampil.
      if (diam && _transaksi != null) return;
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
      appBar: AppBar(title: const Text('Struk Setoran')),
      body: _memuat
          ? const Memuat()
          : _galat != null
          ? TampilanGalat(pesan: _galat!, onCobaLagi: _muatStruk)
          : _transaksi == null
          ? const Center(child: Text('Struk tidak ditemukan'))
          : RefreshIndicator(
              onRefresh: () => _muatStruk(diam: true),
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
    final data = _transaksi!;
    final status = (data['status'] ?? '') as String;
    final kode = (data['kode_transaksi'] ?? '-') as String;
    final details = (data['details'] ?? const []) as List<dynamic>;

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
                  'LIVORA · STRUK SETORAN',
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
                    labelStatusSetor(status),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: _warnaStatusKertas(status),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _baris('No. Struk', kode),
                _baris(
                  'Tanggal',
                  formatTanggalWaktu(data['created_at'] as String?),
                ),
                if ((data['settled_at'] as String?) != null) ...[
                  _baris(
                    'Tanggal Disetujui',
                    formatTanggalWaktu(data['settled_at'] as String?),
                  ),
                ],
                const SizedBox(height: 14),

                // ------- Rincian per jenis sampah -------
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'RINCIAN SETORAN',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.5,
                      color: LivoraTheme.kertasTeksPucat,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (details.isEmpty)
                  Text(
                    'Tidak ada rincian jenis sampah.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: LivoraTheme.kertasTeksSekunder,
                    ),
                  )
                else
                  ...details.map(_barisDetail),
                const SizedBox(height: 14),
                _garisPutusTipis(),
                const SizedBox(height: 12),

                // Total koin, angka besar ala struk termal.
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'TOTAL KOIN',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        color: LivoraTheme.kertasTeksSekunder,
                      ),
                    ),
                    Text(
                      '+${formatKoin(numDari(data['total_koin']))}',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: LivoraTheme.kertasHijau,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                _barcodeDuplikat(kode),
              ],
            ),
          ),

          _garisPutus(),

          // ------- Kaki struk -------
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: Text(
              'Struk ini adalah bukti setoran sampahmu ke Livora.\n'
              'Status koin mengikuti status setoran di atas.',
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

  Widget _barisDetail(dynamic d) {
    final detail = d as Map<String, dynamic>;
    final jenis = (detail['jenis_sampah'] ?? const {}) as Map<String, dynamic>;
    final nama = (jenis['nama_jenis'] ?? 'Sampah') as String;
    final satuan = (jenis['satuan'] ?? 'kg') as String;
    final berat = numDari(detail['jumlah'] ?? detail['berat']);
    final subtotal = numDari(
      detail['koin_subtotal'] ?? detail['subtotal_koin'],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              nama,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: LivoraTheme.kertasTeks,
              ),
            ),
          ),
          Text(
            '${formatBerat(berat).replaceAll(' kg', '')} $satuan',
            style: TextStyle(
              fontSize: 12.5,
              color: LivoraTheme.kertasTeksSekunder,
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 86,
            child: Text(
              '+${formatKoin(subtotal)}',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: LivoraTheme.kertasHijau,
              ),
            ),
          ),
        ],
      ),
    );
  }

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

  Widget _garisPutusTipis() {
    return LayoutBuilder(
      builder: (context, batas) {
        const lebarGaris = 5.0;
        const celah = 4.0;
        final jumlah = (batas.maxWidth / (lebarGaris + celah)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(jumlah, (i) {
            return Container(
              width: lebarGaris,
              height: 1,
              margin: const EdgeInsets.symmetric(horizontal: celah / 2),
              color: LivoraTheme.kertasGaris,
            );
          }),
        );
      },
    );
  }

  /// Barcode dekoratif: deret garis hitam memakai nomor struk.
  Widget _barcodeDuplikat(String kode) {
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
            'Kode setor: $kode',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.5,
              fontFamily: 'monospace',
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
              color: LivoraTheme.kertasHijau,
            ),
          ),
        ),
      ],
    );
  }

  Widget _baris(String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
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
      ),
    );
  }

  /// Warna status khusus kertas putih, tidak ikut tema gelap.
  Color _warnaStatusKertas(String status) {
    switch (status) {
      case 'approved':
      case 'selesai':
        return const Color(0xFF15803D);
      case 'menunggu_konfirmasi':
      case 'pending':
        return const Color(0xFFB45309);
      case 'rejected':
      case 'gagal':
      case 'dibatalkan':
        return const Color(0xFFC62828);
      default:
        return const Color(0xFF5C6E60);
    }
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
          Icon(
            Icons.receipt_long_outlined,
            size: 18,
            color: LivoraTheme.teksKartuHijau,
          ),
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
                        ' Koin masuk setelah admin memverifikasi timbangan. '
                        'Simpan kode ini jika ada angka yang tidak sesuai.',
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
