import 'dart:async';

import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/sesi.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import '../widgets/ui_sukses.dart';
import 'struk_setor_screen.dart';

/// Rincian nominal transaksi setor hasil scan QR.
/// User memeriksa lalu menekan Konfirmasi -> koin cair.
class KonfirmasiSetorScreen extends StatefulWidget {
  const KonfirmasiSetorScreen({super.key, required this.token});

  /// Token QR (tanpa prefix LIVORA-SETOR:).
  final String token;

  @override
  State<KonfirmasiSetorScreen> createState() => _KonfirmasiSetorScreenState();
}

enum _Tahap { memuat, rincian, sukses }

class _KonfirmasiSetorScreenState extends State<KonfirmasiSetorScreen> {
  _Tahap _tahap = _Tahap.memuat;
  Map<String, dynamic>? _transaksi;
  int _sisaDetik = 0;
  Timer? _hitungMundur;

  double? _koinDiperoleh;
  double? _sisaKoin;
  String? _pesanSukses;
  String? _galat;
  bool _mengonfirmasi = false;

  @override
  void initState() {
    super.initState();
    _muatRincian();
  }

  @override
  void dispose() {
    _hitungMundur?.cancel();
    super.dispose();
  }

  Future<void> _muatRincian() async {
    setState(() {
      _tahap = _Tahap.memuat;
      _galat = null;
    });

    try {
      final respons = await ApiClient.post(
        '/transaksi-setor/scan',
        body: {'token': widget.token},
      );
      if (!mounted) return;

      final data = respons['data'] as Map<String, dynamic>;
      setState(() {
        _transaksi = data['transaksi'] as Map<String, dynamic>;
        _sisaDetik = (data['expires_in'] ?? 0) as int;
        _tahap = _Tahap.rincian;
      });
      _mulaiHitungMundur();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isAuthError) {
        await paksaLogout(context);
        return;
      }
      setState(() {
        _galat = e.errorPertama;
        _tahap = _Tahap.rincian;
      });
    }
  }

  void _mulaiHitungMundur() {
    _hitungMundur?.cancel();
    _hitungMundur = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_sisaDetik <= 0) {
        timer.cancel();
        setState(() {});
        return;
      }
      setState(() => _sisaDetik -= 1);
    });
  }

  String get _tampilHitungMundur {
    final menit = (_sisaDetik ~/ 60).toString().padLeft(2, '0');
    final detik = (_sisaDetik % 60).toString().padLeft(2, '0');
    return '$menit:$detik';
  }

  Future<void> _konfirmasi() async {
    setState(() => _mengonfirmasi = true);
    try {
      final respons = await ApiClient.post(
        '/transaksi-setor/konfirmasi',
        body: {'token': widget.token},
      );
      if (!mounted) return;

      final data = respons['data'] as Map<String, dynamic>;
      _hitungMundur?.cancel();
      hapticSukses();
      setState(() {
        _koinDiperoleh = (data['koin_diperoleh'] ?? 0)?.toDouble();
        _sisaKoin = (data['sisa_koin'] ?? 0)?.toDouble();
        _pesanSukses = respons['message'] as String?;
        _tahap = _Tahap.sukses;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isAuthError) {
        await paksaLogout(context);
        return;
      }
      hapticGagal();
      tampilkanSnackbar(context, e.errorPertama, galat: true);
      // QR mungkin sudah kedaluwarsa -> muat ulang rincian.
      if (e.statusCode == 422) _muatRincian();
    } finally {
      if (mounted) setState(() => _mengonfirmasi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _tahap == _Tahap.sukses ? 'Setor Berhasil' : 'Konfirmasi Setor',
        ),
      ),
      body: switch (_tahap) {
        _Tahap.memuat => const Memuat(),
        _Tahap.sukses => _tampilSukses(),
        _Tahap.rincian => _galat != null ? _tampilGalat() : _tampilRincian(),
      },
    );
  }

  Widget _tampilGalat() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: LivoraTheme.bahaya,
            ),
            const SizedBox(height: 12),
            Text(
              _galat!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: LivoraTheme.teksSekunder,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _muatRincian,
              child: const Text('Coba Lagi'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Kembali'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tampilRincian() {
    final t = _transaksi ?? const {};
    final details = (t['details'] ?? const []) as List<dynamic>;
    final totalKoin = numDari(t['total_koin']);
    final kedaluwarsa = _sisaDetik <= 0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _kartuWaktu(kedaluwarsa),
        const SizedBox(height: 14),
        // Kartu rincian: header ikon, baris per jenis sampah, total koin.
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: LivoraTheme.permukaan,
            borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
            boxShadow: LivoraTheme.bayanganKartu(),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: LivoraTheme.hijauMuda,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.scale_outlined,
                      size: 20,
                      color: LivoraTheme.hijau,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rincian Setoran',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: LivoraTheme.teks,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Ditimbang admin di titik Livora',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: LivoraTheme.teksPucat,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              if (details.isEmpty)
                Text(
                  'Tidak ada rincian jenis sampah.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: LivoraTheme.teksSekunder,
                  ),
                )
              else
                ...details.map(_barisRincian),
              const Divider(height: 8),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: LivoraTheme.hijauMuda,
                  borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.stars_rounded,
                      color: LivoraTheme.hijau,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Total Koin yang Akan Diterima',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: LivoraTheme.teks,
                        ),
                      ),
                    ),
                    Text(
                      '+${formatKoin(totalKoin)} koin',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: LivoraTheme.hijauTua,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Koin masuk otomatis ke saldo koin setelah kamu menekan Konfirmasi.',
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.5,
                  color: LivoraTheme.teksPucat,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (kedaluwarsa) ...[
          const TampilanKosong(
            ikon: Icons.timer_off_outlined,
            pesan: 'Waktu konfirmasi habis. Minta petugas membuat QR baru.',
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kembali'),
          ),
        ] else ...[
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _mengonfirmasi ? null : _konfirmasi,
              icon: _mengonfirmasi
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle_outline, size: 20),
              label: Text(
                _mengonfirmasi ? 'Memproses...' : 'Konfirmasi & Cairkan Koin',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: _mengonfirmasi ? null : () => Navigator.pop(context),
            child: const Text('Batalkan'),
          ),
        ],
      ],
    );
  }

  /// Kartu hitung mundur di atas rincian, informasi paling penting
  /// sebelum user menekan konfirmasi.
  Widget _kartuWaktu(bool kedaluwarsa) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kedaluwarsa ? LivoraTheme.bahaya : LivoraTheme.hijauHero,
        borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              kedaluwarsa ? Icons.timer_off_outlined : Icons.timer_outlined,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kedaluwarsa
                      ? 'Waktu konfirmasi habis'
                      : 'Sisa waktu konfirmasi',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: LivoraTheme.teksKartuHijau,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  kedaluwarsa ? '00:00' : _tampilHitungMundur,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              kedaluwarsa ? 'Kedaluwarsa' : 'QR masih berlaku',
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Satu baris jenis sampah: ikon satuan, nama, jumlah, dan koin.
  Widget _barisRincian(dynamic d) {
    final detail = d as Map<String, dynamic>;
    final jenis = (detail['jenis_sampah'] ?? const {}) as Map<String, dynamic>;
    final berat = numDari(detail['jumlah'] ?? detail['berat']);
    final subtotal = numDari(
      detail['koin_subtotal'] ?? detail['subtotal_koin'],
    );
    final satuan = (jenis['satuan'] ?? 'kg') as String;
    final ikon = satuan == 'liter'
        ? Icons.water_drop_outlined
        : satuan == 'pcs'
        ? Icons.inventory_2_outlined
        : Icons.recycling;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: LivoraTheme.hijauMuda,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(ikon, size: 19, color: LivoraTheme.hijau),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (jenis['nama_jenis'] ?? 'Sampah') as String,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: LivoraTheme.teks,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  '${formatBerat(berat).replaceAll(' kg', '')} $satuan',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: LivoraTheme.teksSekunder,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '+${formatKoin(subtotal)}',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: LivoraTheme.hijauTua,
                ),
              ),
              Text(
                'koin',
                style: TextStyle(
                  fontSize: 10.5,
                  color: LivoraTheme.teksPucat,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Buka struk setoran dari layar sukses (id transaksi sudah dimuat).
  void _bukaStruk() {
    final id = (_transaksi?['id'] as num?)?.toInt();
    if (id == null) {
      tampilkanSnackbar(context, 'Struk belum tersedia.', galat: true);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => StrukSetorScreen(transaksiId: id)),
    );
  }

  Widget _tampilSukses() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 20),
        Center(
          child: Container(
            width: 92,
            height: 92,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: LivoraTheme.hijauMuda,
              shape: BoxShape.circle,
            ),
            child: Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                color: LivoraTheme.hijau,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 38,
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Koin Berhasil Masuk Saldo',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: LivoraTheme.teks,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _pesanSukses ?? 'Konfirmasi berhasil.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            height: 1.5,
            color: LivoraTheme.teksSekunder,
          ),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: LivoraTheme.permukaan,
            borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
            border: Border.all(color: LivoraTheme.garis),
            boxShadow: LivoraTheme.bayanganKartu(),
          ),
          child: Column(
            children: [
              Text(
                'KOIN DIPEROLEH',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: LivoraTheme.teksPucat,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '+${formatKoin(_koinDiperoleh ?? 0)}',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: LivoraTheme.hijauTua,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total saldo koin',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: LivoraTheme.teksSekunder,
                    ),
                  ),
                  Text(
                    '${formatKoin(_sisaKoin ?? 0)} koin',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: LivoraTheme.teks,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Selesai',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
            ),
          ),
        ),
        const SizedBox(height: 2),
        TextButton.icon(
          onPressed: _bukaStruk,
          icon: const Icon(Icons.visibility_outlined, size: 18),
          label: const Text(
            'Lihat Struk Setoran',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
