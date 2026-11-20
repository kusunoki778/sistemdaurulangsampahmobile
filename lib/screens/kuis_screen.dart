import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/sesi.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import '../widgets/ui_sukses.dart';

/// Kuis harian: daftar kuis aktif -> kerjakan -> hasil -> riwayat.
class KuisScreen extends StatefulWidget {
  const KuisScreen({super.key});

  @override
  State<KuisScreen> createState() => _KuisScreenState();
}

class _KuisScreenState extends State<KuisScreen> {
  /// Seluruh kuis aktif dari server. Member memilih mana yang dikerjakan.
  List<dynamic> _daftarKuis = const [];

  /// Kuis yang sedang dikerjakan. Null = masih di tampilan daftar.
  Map<String, dynamic>? _quiz;
  List<dynamic> _pertanyaan = const [];
  bool _sudahDikerjakan = false;
  Map<String, dynamic>? _attempt;
  List<dynamic> _riwayat = const [];

  // Jawaban per indeks pertanyaan: 'a' | 'b' | 'c' | 'd'.
  final Map<int, String> _jawaban = {};

  bool _memuat = true;
  bool _mengirim = false;
  String? _galat;

  static const _labelOpsi = {'a': 'A', 'b': 'B', 'c': 'C', 'd': 'D'};

  @override
  void initState() {
    super.initState();
    _muatUlang();
  }

  Future<void> _muatUlang() async {
    setState(() {
      _memuat = _quiz == null;
      _galat = null;
    });

    try {
      final hasil = await Future.wait([
        ApiClient.get('/quizzes/daily'),
        ApiClient.get('/quizzes/history'),
      ]);
      if (!mounted) return;

      final dataKuis = hasil[0]['data'] as Map<String, dynamic>? ?? const {};
      final daftar = (dataKuis['daftar'] ?? const []) as List<dynamic>;

      setState(() {
        _daftarKuis = daftar;

        // Kuis yang sedang dikerjakan dipertahankan saat menyegarkan.
        // Saat belum ada kuis dipilih, _quiz dibiarkan kosong supaya yang
        // tampil adalah daftar seluruh kuis aktif, bukan satu kuis terbaru.
        final terpilih = _quiz;
        final masihAda =
            terpilih != null && daftar.any((k) => (k as Map)['id'] == terpilih['id']);

        if (terpilih == null) {
          _pertanyaan = const [];
          _sudahDikerjakan = false;
          _attempt = null;
        } else if (masihAda) {
          final ringkasan = _ringkasanKuis(terpilih['id']);
          _sudahDikerjakan = ringkasan['already_attempted'] == true;
          _attempt = {'skor': ringkasan['skor']};
        } else {
          // Kuis yang sedang dikerjakan sudah tidak aktif atau dihapus admin.
          _quiz = null;
          _pertanyaan = const [];
          _sudahDikerjakan = false;
          _attempt = null;
        }

        _riwayat = ((hasil[1]['data']?['data'] ?? const []) as List<dynamic>);
        _memuat = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isAuthError) {
        await paksaLogout(context);
        return;
      }
      // 404 = belum ada kuis hari ini; bukan galat fatal.
      if (e.statusCode == 404) {
        setState(() {
          _quiz = null;
          _memuat = false;
        });
        return;
      }
      setState(() {
        _galat = e.message;
        _memuat = false;
      });
    }
  }

  /// Ringkasan satu kuis dari daftar (koin, jumlah soal, status hari ini).
  Map<String, dynamic> _ringkasanKuis(Object? id) {
    for (final k in _daftarKuis) {
      final m = k as Map<String, dynamic>;
      if (m['id'] == id) return m;
    }
    return const {};
  }

  /// Buka satu kuis: muat soalnya, lalu tampilkan halaman pengerjaan.
  Future<void> _pilihKuis(Map<String, dynamic> ringkasan) async {
    setState(() {
      _memuat = true;
      _galat = null;
    });

    try {
      final respons = await ApiClient.get('/quizzes/daily');
      if (!mounted) return;

      final dataKuis = (respons['data'] ?? const {}) as Map<String, dynamic>;
      final terbaru = (dataKuis['quiz'] ?? const {}) as Map<String, dynamic>;

      // Server mengirim soal lengkap hanya untuk kuis terbaru. Kuis lain
      // diambil soalnya dari endpoint daftar soal.
      final soal = ringkasan['id'] == terbaru['id']
          ? (terbaru['questions'] ?? const []) as List<dynamic>
          : await _ambilSoal(ringkasan['id']);

      if (!mounted) return;

      setState(() {
        _quiz = {...ringkasan, 'questions': soal};
        _pertanyaan = soal;
        _sudahDikerjakan = ringkasan['already_attempted'] == true;
        _attempt = {'skor': ringkasan['skor']};
        _jawaban.clear();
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

  /// Ambil daftar soal satu kuis dari endpoint publik.
  Future<List<dynamic>> _ambilSoal(Object? quizId) async {
    final respons = await ApiClient.get('/quizzes/$quizId/soal');
    final data = respons['data'];
    if (data is List) return data;
    return (data?['data'] ?? const []) as List<dynamic>;
  }

  /// Kembali ke tampilan daftar kuis.
  void _tutupKuis() {
    setState(() {
      _quiz = null;
      _pertanyaan = const [];
      _jawaban.clear();
      _sudahDikerjakan = false;
      _attempt = null;
    });
  }

  Future<void> _kirimJawaban() async {
    if (_jawaban.length < _pertanyaan.length) {
      tampilkanSnackbar(
        context,
        'Jawab semua pertanyaan terlebih dahulu.',
        galat: true,
      );
      return;
    }

    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kirim jawaban?'),
        content: const Text(
          'Kuis hanya bisa dikerjakan sekali per hari. Pastikan jawabanmu sudah benar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Periksa Lagi'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kirim'),
          ),
        ],
      ),
    );

    if (konfirmasi != true || !mounted) return;

    setState(() => _mengirim = true);
    try {
      final respons = await ApiClient.post(
        '/quizzes/${_quiz!['id']}/submit',
        body: {
          'answers': [for (var i = 0; i < _pertanyaan.length; i++) _jawaban[i]],
        },
      );
      if (!mounted) return;

      final data = respons['data'] as Map<String, dynamic>;
      final lulus = data['lulus'] == true;
      final koin = numDari(data['koin_diperoleh']);
      final skor = data['skor'] ?? 0;

      if (lulus && koin > 0) {
        // Lulus dan dapat koin: ganti dialog lama dengan overlay konfeti.
        hapticSukses();
        tampilkanSuksesKonfeti(
          context,
          judul: 'Kuis Selesai',
          penjelas:
              'Skor $skor. +${formatKoin(koin)} koin masuk ke saldo koinmu.',
        );
      } else {
        // Belum lulus / tanpa koin: dialog hasil tetap dipakai.
        await _tampilkanHasil(data);
      }
      _tutupKuis();
      await _muatUlang();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isAuthError) {
        await paksaLogout(context);
        return;
      }
      hapticGagal();
      tampilkanSnackbar(context, e.errorPertama, galat: true);
      await _muatUlang();
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  Future<void> _tampilkanHasil(Map<String, dynamic> data) {
    final lulus = data['lulus'] == true;
    final koin = numDari(data['koin_diperoleh']);

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(lulus ? 'Selamat, kamu lulus!' : 'Belum lulus'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Benar ${data['benar']} dari ${data['total']} soal. Skor ${data['skor']}.',
              style: TextStyle(color: LivoraTheme.teks),
            ),
            const SizedBox(height: 8),
            Text(
              lulus && koin > 0
                  ? 'Koin diperoleh: +${formatKoin(koin)}'
                  : 'Koin tidak diperoleh kali ini. Coba lagi besok.',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: lulus && koin > 0
                    ? LivoraTheme.hijau
                    : LivoraTheme.teksSekunder,
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_quiz == null ? 'Kuis Harian' : 'Kerjakan Kuis'),
        leading: _quiz == null
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Kembali ke daftar kuis',
                onPressed: _tutupKuis,
              ),
      ),
      body: _memuat
          ? const BarisSkeleton(jumlahBaris: 3)
          : _galat != null
          ? TampilanGalat(pesan: _galat!, onCobaLagi: _muatUlang)
          : RefreshIndicator(
              onRefresh: _muatUlang,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_quiz == null)
                    ..._tampilanDaftarKuis()
                  else ...[
                    _kartuKuis(),
                    const SizedBox(height: 16),
                    if (_pertanyaan.isEmpty)
                      const TampilanKosong(
                        ikon: Icons.quiz_outlined,
                        pesan: 'Kuis ini belum punya soal. Coba kuis lain.',
                      )
                    else
                      ..._daftarPertanyaan(),
                    if (!_sudahDikerjakan) ...[
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: _mengirim ? null : _kirimJawaban,
                        child: _mengirim
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Kirim Jawaban'),
                      ),
                    ],
                    const SizedBox(height: 16),
                    _kartuRiwayat(),
                  ],
                ],
              ),
            ),
    );
  }

  /// Daftar seluruh kuis aktif, masing-masing dengan tombol kerjakan.
  List<Widget> _tampilanDaftarKuis() {
    if (_daftarKuis.isEmpty) {
      return const [
        TampilanKosong(
          ikon: Icons.quiz_outlined,
          pesan: 'Belum ada kuis harian tersedia saat ini.',
        ),
      ];
    }

    return [
      Text(
        'Pilih kuis yang ingin kamu kerjakan',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: LivoraTheme.teksSekunder,
        ),
      ),
      const SizedBox(height: 10),
      for (final item in _daftarKuis)
        _kartuDaftarKuis(item as Map<String, dynamic>),
      const SizedBox(height: 16),
      _kartuRiwayat(),
    ];
  }

  Widget _kartuDaftarKuis(Map<String, dynamic> kuis) {
    final judul = (kuis['judul'] ?? 'Kuis Harian') as String;
    final deskripsi = (kuis['deskripsi'] ?? '') as String;
    final koin = numDari(kuis['koin_reward']);
    final jumlahSoal = kuis['jumlah_soal'] ?? 0;
    final selesai = kuis['already_attempted'] == true;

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
                    judul,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: LivoraTheme.teks,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ChipStatus(
                  label: '+${formatKoin(koin)} koin',
                  warna: LivoraTheme.hijau,
                ),
              ],
            ),
            if (deskripsi.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                deskripsi,
                style: TextStyle(
                  fontSize: 12.5,
                  color: LivoraTheme.teksSekunder,
                  height: 1.5,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              '$jumlahSoal soal',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: LivoraTheme.teksPucat,
              ),
            ),
            const SizedBox(height: 12),
            if (selesai)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: LivoraTheme.hijauMuda,
                  borderRadius: BorderRadius.circular(LivoraTheme.radiusKecil),
                ),
                child: Text(
                  'Sudah dikerjakan hari ini, skor ${kuis['skor'] ?? 0}. '
                  'Kembali lagi besok.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: LivoraTheme.hijauTua,
                    height: 1.5,
                  ),
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => _pilihKuis(kuis),
                  child: const Text('Kerjakan'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _kartuKuis() {
    final judul = (_quiz?['judul'] ?? 'Kuis Harian') as String;
    final deskripsi = (_quiz?['deskripsi'] ?? '') as String;
    final koinReward = numDari(_quiz?['koin_reward']);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Kuis Hari Ini',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: LivoraTheme.teksSekunder,
                    ),
                  ),
                ),
                ChipStatus(
                  label: '+${formatKoin(koinReward)} koin',
                  warna: LivoraTheme.hijau,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              judul,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: LivoraTheme.teks,
              ),
            ),
            if (deskripsi.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                deskripsi,
                style: TextStyle(
                  fontSize: 13,
                  color: LivoraTheme.teksSekunder,
                  height: 1.5,
                ),
              ),
            ],
            if (_sudahDikerjakan) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: LivoraTheme.hijauMuda,
                  borderRadius: BorderRadius.circular(LivoraTheme.radiusKecil),
                ),
                child: Text(
                  'Sudah dikerjakan hari ini - skor ${_attempt?['skor'] ?? 0}. '
                  'Kembali lagi besok untuk kuis baru.',
                  style: TextStyle(
                    fontSize: 13,
                    color: LivoraTheme.hijauTua,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _daftarPertanyaan() {
    return List.generate(_pertanyaan.length, (indeks) {
      final p = _pertanyaan[indeks] as Map<String, dynamic>;
      final terkunci = _sudahDikerjakan;

      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pertanyaan ${indeks + 1}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: LivoraTheme.hijauTua,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                (p['pertanyaan'] ?? '') as String,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: LivoraTheme.teks,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              RadioGroup<String>(
                groupValue: _jawaban[indeks],
                onChanged: (nilai) {
                  if (terkunci || nilai == null) return;
                  setState(() => _jawaban[indeks] = nilai);
                },
                child: Column(
                  children: [
                    for (final entri in _labelOpsi.entries)
                      Builder(
                        builder: (context) {
                          final kunci = entri.key;
                          final teksOpsi = (p['opsi_$kunci'] ?? '') as String;
                          return RadioListTile<String>(
                            value: kunci,
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: Text(
                              '${entri.value}. $teksOpsi',
                              style: TextStyle(
                                fontSize: 13.5,
                                color: LivoraTheme.teks,
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _kartuRiwayat() {
    return KartuSection(
      judul: 'Riwayat Kuis',
      child: _riwayat.isEmpty
          ? Text(
              'Belum ada riwayat kuis.',
              style: TextStyle(fontSize: 13, color: LivoraTheme.teksSekunder),
            )
          : Column(
              children: [
                for (final item in _riwayat)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ((item['quiz'] ?? const {})['judul'] ?? 'Kuis')
                                    as String,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: LivoraTheme.teks,
                                ),
                              ),
                              Text(
                                formatTanggalWaktu(
                                  item['created_at'] as String?,
                                ),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: LivoraTheme.teksSekunder,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ChipStatus(
                          label: 'Skor ${item['skor'] ?? 0}',
                          warna: item['lulus'] == true
                              ? LivoraTheme.hijau
                              : LivoraTheme.peringatan,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
