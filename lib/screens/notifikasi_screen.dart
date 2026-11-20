import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';

/// Kapan user terakhir membuka halaman notifikasi (untuk badge bel di
/// beranda). Disimpan di SharedPreferences per perangkat.
const String kunciNotifikasiTerlihat = 'livora_notif_terlihat_at';

/// Waktu terakhir notifikasi dilihat (null = belum pernah).
Future<DateTime?> bacaNotifikasiTerlihat() async {
  final prefs = await SharedPreferences.getInstance();
  final iso = prefs.getString(kunciNotifikasiTerlihat);
  if (iso == null) return null;
  return DateTime.tryParse(iso)?.toLocal();
}

/// Tandai notifikasi sudah dilihat sekarang.
Future<void> tandaiNotifikasiTerlihat() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(
    kunciNotifikasiTerlihat,
    DateTime.now().toUtc().toIso8601String(),
  );
}

/// Halaman notifikasi gabungan: transaksi koin + riwayat penukaran reward.
/// Satu feed kronologis dengan ikon/judul berbeda per tipe, pengganti tombol
/// reload di beranda (feedback user: tombol bel).
class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = _items.isEmpty;
      _galat = null;
    });

    try {
      final hasil = await Future.wait([
        ApiClient.get('/transaksi-koin'),
        ApiClient.get('/permintaan-reward'),
        bacaNotifikasiTerlihat(),
      ]);
      if (!mounted) return;

      final terlihat = hasil[2] as DateTime?;

      // Kedua endpoint memakai paginator Laravel: bagian .data di dalam .data.
      final koin = _ambilList(hasil[0]);
      final reward = _ambilList(hasil[1]);

      final gabungan = <Map<String, dynamic>>[];

      for (final t in koin) {
        if (t is! Map<String, dynamic>) continue;
        final masuk = numDari(t['jumlah_koin']) > 0;
        gabungan.add({
          'waktu': t['created_at'],
          'ikon': masuk ? Icons.arrow_downward : Icons.arrow_upward,
          'warna': masuk ? LivoraTheme.hijau : LivoraTheme.bahaya,
          'judul': (t['keterangan'] ?? 'Transaksi koin').toString(),
          'sub': formatKoin(t['jumlah_koin']),
          'baru': _adalahBaru(t['created_at'], terlihat),
        });
      }

      for (final r in reward) {
        if (r is! Map<String, dynamic>) continue;
        final status = (r['status'] ?? '').toString();
        final rw = (r['reward'] ?? {}) as Map<String, dynamic>;
        gabungan.add({
          'waktu': r['created_at'],
          'ikon': Icons.redeem_outlined,
          'warna': LivoraTheme.hijauTua,
          'judul':
              'Tukar reward: ${rw['nama_reward'] ?? 'Reward'}',
          'sub': labelStatusReward(status),
          'baru': _adalahBaru(r['created_at'], terlihat),
        });
      }

      gabungan.sort((a, b) => (b['waktu'] ?? '').toString().compareTo(
            (a['waktu'] ?? '').toString(),
          ));

      setState(() {
        _items = gabungan;
        _memuat = false;
      });

      // Sudah dilihat, badge bel di beranda menyala lagi hanya
      // untuk aktivitas SETELAH momen ini.
      await tandaiNotifikasiTerlihat();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = e.message;
        _memuat = false;
      });
    }
  }

  /// Paginator Laravel: {data: {data: [...] }}.
  List<dynamic> _ambilList(dynamic respons) {
    final blok = (respons?['data'] ?? const {});
    if (blok is Map<String, dynamic>) {
      return (blok['data'] ?? const []) as List<dynamic>;
    }
    if (blok is List) return blok;
    return const [];
  }

  bool _adalahBaru(dynamic waktu, DateTime? terlihat) {
    if (waktu == null || terlihat == null) return false;
    final t = DateTime.tryParse(waktu.toString())?.toLocal();
    if (t == null) return false;
    return t.isAfter(terlihat);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Aktivitas')),
      body: _memuat
          ? const BarisSkeleton(jumlahBaris: 4)
          : _galat != null
          ? TampilanGalat(pesan: _galat!, onCobaLagi: _muat)
          : _items.isEmpty
          ? const Center(
              child: TampilanKosong(
                pesan: 'Belum ada aktivitas.\nSetor sampah atau tukar hadiah '
                    'untuk memulai!',
              ),
            )
          : RefreshIndicator(
              onRefresh: _muat,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _items.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final item = _items[i];
                  final baru = item['baru'] == true;
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: baru
                          ? LivoraTheme.hijauMuda
                          : LivoraTheme.permukaan,
                      borderRadius:
                          BorderRadius.circular(LivoraTheme.radiusSedang),
                      border: Border.all(
                        color: baru ? LivoraTheme.hijau : LivoraTheme.garis,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: (item['warna'] as Color).withValues(
                              alpha: 0.12,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            item['ikon'] as IconData,
                            size: 18,
                            color: item['warna'] as Color,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item['judul'].toString(),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: LivoraTheme.teks,
                                      ),
                                    ),
                                  ),
                                  if (baru)
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: LivoraTheme.hijau,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item['sub'].toString(),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: LivoraTheme.teksSekunder,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                formatTanggalWaktu(item['waktu']),
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: LivoraTheme.teksPucat,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }
}
