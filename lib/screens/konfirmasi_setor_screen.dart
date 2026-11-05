import 'dart:async';

import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/sesi.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';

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
      final respons = await ApiClient.post('/transaksi-setor/scan', body: {
        'token': widget.token,
      });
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
      final respons = await ApiClient.post('/transaksi-setor/konfirmasi', body: {
        'token': widget.token,
      });
      if (!mounted) return;

      final data = respons['data'] as Map<String, dynamic>;
      _hitungMundur?.cancel();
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
      appBar: AppBar(title: Text(_tahap == _Tahap.sukses ? 'Setor Berhasil' : 'Konfirmasi Setor')),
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
            const Icon(Icons.error_outline, size: 48, color: LivoraTheme.bahaya),
            const SizedBox(height: 12),
            Text(
              _galat!,
              textAlign: TextAlign.center,
              style: const TextStyle(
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
    final totalKoin = (t['total_koin'] ?? 0) as num;
    final kedaluwarsa = _sisaDetik <= 0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Kartu rincian.
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Rincian Setoran',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: LivoraTheme.teks,
                        ),
                      ),
                    ),
                    ChipStatus(
                      label: kedaluwarsa ? 'Kedaluwarsa' : 'Berlaku $_tampilHitungMundur',
                      warna: kedaluwarsa ? LivoraTheme.bahaya : LivoraTheme.hijau,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Ditimbang oleh admin di titik Livora. Periksa rincian sebelum mengonfirmasi.',
                  style: const TextStyle(fontSize: 12.5, color: LivoraTheme.teksSekunder, height: 1.5),
                ),
                const Divider(height: 24),
                ...details.map((d) {
                  final detail = d as Map<String, dynamic>;
                  final jenis = (detail['jenis_sampah'] ?? const {}) as Map<String, dynamic>;
                  final berat = (detail['berat'] ?? 0) as num;
                  final subtotal = (detail['subtotal_koin'] ?? 0) as num;
                  final satuan = (jenis['satuan'] ?? 'kg') as String;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (jenis['nama_jenis'] ?? 'Sampah') as String,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: LivoraTheme.teks,
                                ),
                              ),
                              Text(
                                '${formatBerat(berat).replaceAll(' kg', '')} $satuan',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: LivoraTheme.teksSekunder,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '+${formatKoin(subtotal)} koin',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: LivoraTheme.hijauTua,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const Divider(height: 8),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Koin Diterima',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: LivoraTheme.teks,
                      ),
                    ),
                    Text(
                      '+${formatKoin(totalKoin)} koin',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: LivoraTheme.hijau,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (kedaluwarsa) ...[
          const TampilanKosong(
            ikon: Icons.timer_off_outlined,
            pesan: 'Waktu konfirmasi habis. Minta admin menerbitkan QR baru.',
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kembali'),
          ),
        ] else ...[
          FilledButton(
            onPressed: _mengonfirmasi ? null : _konfirmasi,
            child: _mengonfirmasi
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : const Text('Konfirmasi & Cairkan Koin'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _mengonfirmasi ? null : () => Navigator.pop(context),
            child: const Text('Batalkan'),
          ),
        ],
      ],
    );
  }

  Widget _tampilSukses() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: LivoraTheme.hijau,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, color: Colors.white, size: 40),
            ),
            const SizedBox(height: 20),
            const Text(
              'Koin Berhasil Dicairkan',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: LivoraTheme.teks,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _pesanSukses ?? 'Konfirmasi berhasil.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: LivoraTheme.teksSekunder,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: LivoraTheme.hijauMuda,
                borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
              ),
              child: Column(
                children: [
                  const Text(
                    'Koin Diperoleh',
                    style: TextStyle(fontSize: 12, color: LivoraTheme.teksSekunder),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '+${formatKoin(_koinDiperoleh ?? 0)} koin',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: LivoraTheme.hijauTua,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Saldo sekarang: ${formatKoin(_sisaKoin ?? 0)} koin',
                    style: const TextStyle(fontSize: 13, color: LivoraTheme.teksSekunder),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Selesai'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
