import 'dart:async';

import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import '../widgets/ui_sukses.dart';

/// Layar konfirmasi pencairan koin ke e-wallet.
///
/// Form tujuan sudah diisi di sheet "Tukar Koin ke Saldo". Layar ini hanya
/// menampilkan ringkasan, mengirim pencairan, lalu memantau statusnya.
///
/// Status dana dipantau dua jalur supaya member tidak perlu melakukan apa pun
/// secara manual:
/// 1. Webhook dari penyedia pembayaran, diproses di server.
/// 2. Polling berkala ke server selagi layar ini terbuka.
class PayoutSandboxScreen extends StatefulWidget {
  final Map<String, dynamic> data;

  const PayoutSandboxScreen({super.key, required this.data});

  @override
  State<PayoutSandboxScreen> createState() => _PayoutSandboxScreenState();
}

class _PayoutSandboxScreenState extends State<PayoutSandboxScreen> {
  static const _labelChannel = <String, String>{
    'DANA': 'DANA',
    'OVO': 'OVO',
    'SHOPEEPAY': 'ShopeePay',
    'LINKAJA': 'LinkAja',
    'ASTRAPAY': 'AstraPay',
  };

  /// Jeda antar polling status selagi menunggu dana masuk.
  static const _jedaPolling = Duration(seconds: 8);

  bool _memproses = false;
  bool _terkirim = false;
  bool _selesai = false;
  Timer? _timer;

  Map<String, dynamic> get data => widget.data;

  String get _channel => '${data['metode'] ?? 'dana'}'.toUpperCase();

  String get _channelLabel => _labelChannel[_channel] ?? _channel;

  String get _nomor => '${data['nomor_tujuan'] ?? ''}';

  String get _nama => '${data['nama_pemilik'] ?? ''}';

  /// Nominal hasil hitung server. Layar ini tidak pernah menghitung sendiri.
  double get _nilaiRupiah => numDari(data['nilai_rupiah']);

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Kirim pencairan. Koin tetap ditahan sampai dana benar-benar terkirim.
  Future<void> _kirimPayout() async {
    setState(() => _memproses = true);
    try {
      await ApiClient.post(
        '/permintaan-reward/${data['permintaan_id']}/xendit-payout',
        body: {
          'channel': _channel,
          'nomor': _nomor,
          'nama_pemilik': _nama,
        },
      );

      if (!mounted) return;
      setState(() {
        _memproses = false;
        _terkirim = true;
      });
      hapticSukses();
      tampilkanSnackbar(
        context,
        'Pencairan sudah dikirim ke $_channelLabel. Status akan diperbarui '
        'otomatis, kamu juga bisa menekan Cek Status Pencairan.',
      );
      _mulaiPolling();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _memproses = false);
      hapticGagal();
      tampilkanSnackbar(context, e.errorPertama, galat: true);
    }
  }

  /// Pantau status tanpa membuat member menekan tombol berulang kali.
  void _mulaiPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(_jedaPolling, (_) {
      if (!mounted || _selesai) {
        _timer?.cancel();
        return;
      }
      _cekStatusPayout(diam: true);
    });
  }

  /// Cek status pencairan ke server.
  ///
  /// Server menjawab `status: success` bila dana sudah masuk, dan
  /// `status: pending` (HTTP 202) bila masih diproses. Keduanya bukan galat,
  /// jadi keduanya ditangani terpisah dari [ApiException].
  Future<void> _cekStatusPayout({bool diam = false}) async {
    if (_memproses) return;
    if (!diam) setState(() => _memproses = true);

    try {
      final respons = await ApiClient.post(
        '/permintaan-reward/${data['permintaan_id']}/xendit-cek',
        body: {},
      );

      if (!mounted) return;

      final statusServer = '${respons['status'] ?? ''}';
      final hasil = (respons['data'] ?? const {}) as Map<String, dynamic>;

      if (statusServer != 'success') {
        // Masih diproses: jangan tampilkan apa pun saat polling otomatis,
        // cukup perbarui saat member menekan tombol sendiri.
        if (!diam) {
          setState(() => _memproses = false);
          tampilkanSnackbar(
            context,
            'Dana sedang dalam perjalanan ke $_channelLabel. Status akan '
            'diperbarui otomatis.',
          );
          _mulaiPolling();
        }
        return;
      }

      _timer?.cancel();
      final nilai = numDari(hasil['nilai_rupiah']);
      setState(() {
        _memproses = false;
        _selesai = true;
      });
      hapticSukses();

      // Pakai overlay sukses yang sama dengan klaim misi dan kuis, supaya
      // seluruh popup sukses di aplikasi terlihat konsisten.
      tampilkanSuksesKonfeti(
        context,
        judul: 'Saldo sudah masuk',
        penjelas:
            '${formatRupiah(nilai)} sudah dikirim ke $_channelLabel $_nomor.',
      );
      await Future<void>.delayed(const Duration(milliseconds: 1400));

      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _memproses = false);
      if (!diam) {
        hapticGagal();
        tampilkanSnackbar(context, e.errorPertama, galat: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final koin = data['jumlah_koin'] ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Konfirmasi Pencairan')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: LivoraTheme.hijauMuda,
                borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
              ),
              child: Column(
                children: [
                  Text(
                    'Jumlah yang akan dikirim',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: LivoraTheme.teksSekunder,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formatRupiah(_nilaiRupiah),
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: LivoraTheme.hijauTua,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'dari ${formatKoin(koin)} koin',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: LivoraTheme.teksPucat,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Ringkasan tujuan: form tidak diulang di sini.
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: LivoraTheme.permukaan,
                borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
                border: Border.all(color: LivoraTheme.garis),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tujuan pencairan',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: LivoraTheme.teks,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _barisDetail('E-wallet', _channelLabel),
                  _barisDetail('Nomor tujuan', _nomor),
                  _barisDetail('Nama pemilik', _nama),
                  _barisDetail('Kode klaim', '${data['kode_klaim'] ?? '-'}'),
                  const SizedBox(height: 8),
                  Text(
                    'Salah nomor atau nama? Tekan Kembali, lalu isi ulang '
                    'data tujuan.',
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.4,
                      color: LivoraTheme.teksPucat,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Langkah singkat supaya alur tidak membingungkan.
            _langkah(1, 'Pengajuan dibuat, koin ditahan', selesai: true),
            _langkah(2, 'Kirim ke e-wallet', selesai: _terkirim),
            _langkah(3, 'Dana masuk, koin dipotong', selesai: _selesai),
            const SizedBox(height: 18),

            if (!_terkirim)
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _memproses ? null : _kirimPayout,
                icon: _memproses
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_outlined, size: 20),
                label: Text(
                  _memproses ? 'Mengirim...' : 'Kirim ke E-wallet Sekarang',
                ),
              )
            else ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: LivoraTheme.hijauMuda,
                  borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.schedule,
                      size: 18,
                      color: LivoraTheme.hijauTua,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Dana sedang diteruskan ke $_channelLabel. Status '
                        'diperbarui otomatis dan kamu akan menerima notifikasi '
                        'saat dana masuk. Layar ini boleh ditutup.',
                        style: TextStyle(
                          fontSize: 12,
                          color: LivoraTheme.hijauTua,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _memproses ? null : () => _cekStatusPayout(),
                icon: _memproses
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.refresh, size: 20),
                label: Text(
                  _memproses ? 'Memeriksa status...' : 'Cek Status Pencairan',
                ),
              ),
            ],
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _memproses
                  ? null
                  : () => Navigator.pop(context, false),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Kembali'),
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: LivoraTheme.latar,
                borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.shield_outlined,
                    size: 18,
                    color: LivoraTheme.teksSekunder,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Koin hanya dipotong setelah dana benar-benar terkirim. '
                      'Kalau pencairan gagal, koin otomatis dikembalikan ke '
                      'saldo koinmu.',
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.4,
                        color: LivoraTheme.teksSekunder,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _langkah(int nomor, String teks, {required bool selesai}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selesai ? LivoraTheme.hijauTombol : LivoraTheme.latar,
              shape: BoxShape.circle,
              border: Border.all(
                color: selesai ? Colors.transparent : LivoraTheme.garis,
              ),
            ),
            child: selesai
                ? const Icon(Icons.check, size: 13, color: Colors.white)
                : Text(
                    '$nomor',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: LivoraTheme.teksSekunder,
                    ),
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              teks,
              style: TextStyle(
                fontSize: 12.5,
                color: selesai ? LivoraTheme.teks : LivoraTheme.teksSekunder,
                fontWeight: selesai ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _barisDetail(String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(fontSize: 12, color: LivoraTheme.teksSekunder),
            ),
          ),
          Expanded(
            child: Text(
              nilai,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: LivoraTheme.teks,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
