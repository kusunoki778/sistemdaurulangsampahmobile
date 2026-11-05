import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/sesi.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';

/// Kuis harian: daftar kuis aktif -> kerjakan -> hasil -> riwayat.
class KuisScreen extends StatefulWidget {
  const KuisScreen({super.key});

  @override
  State<KuisScreen> createState() => _KuisScreenState();
}

class _KuisScreenState extends State<KuisScreen> {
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
      final quiz = dataKuis['quiz'] as Map<String, dynamic>?;

      setState(() {
        _quiz = quiz;
        _pertanyaan = (quiz?['questions'] ?? const []) as List<dynamic>;
        _sudahDikerjakan = dataKuis['already_attempted'] == true;
        _attempt = dataKuis['attempt'] as Map<String, dynamic>?;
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

  Future<void> _kirimJawaban() async {
    if (_jawaban.length < _pertanyaan.length) {
      tampilkanSnackbar(context, 'Jawab semua pertanyaan terlebih dahulu.', galat: true);
      return;
    }

    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kirim jawaban?'),
        content: const Text('Kuis hanya bisa dikerjakan sekali per hari. Pastikan jawabanmu sudah benar.'),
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
      final respons = await ApiClient.post('/quizzes/${_quiz!['id']}/submit', body: {
        'answers': [
          for (var i = 0; i < _pertanyaan.length; i++) _jawaban[i],
        ],
      });
      if (!mounted) return;

      final data = respons['data'] as Map<String, dynamic>;
      await _tampilkanHasil(data);
      await _muatUlang();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isAuthError) {
        await paksaLogout(context);
        return;
      }
      tampilkanSnackbar(context, e.errorPertama, galat: true);
      await _muatUlang();
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  Future<void> _tampilkanHasil(Map<String, dynamic> data) {
    final lulus = data['lulus'] == true;
    final koin = (data['koin_diperoleh'] ?? 0) as num;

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
              'Skor: ${data['skor']} (benar ${data['benar']} dari ${data['total']})',
              style: const TextStyle(color: LivoraTheme.teks),
            ),
            const SizedBox(height: 8),
            Text(
              lulus && koin > 0
                  ? 'Koin diperoleh: +${formatKoin(koin)}'
                  : 'Koin tidak diperoleh kali ini. Coba lagi besok.',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: lulus && koin > 0 ? LivoraTheme.hijau : LivoraTheme.teksSekunder,
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Oke'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kuis Harian')),
      body: _memuat
          ? const Memuat()
          : _galat != null
              ? TampilanGalat(pesan: _galat!, onCobaLagi: _muatUlang)
              : RefreshIndicator(
                  onRefresh: _muatUlang,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (_quiz == null)
                        const TampilanKosong(
                          ikon: Icons.quiz_outlined,
                          pesan: 'Belum ada kuis harian tersedia saat ini.',
                        )
                      else ...[
                        _kartuKuis(),
                        const SizedBox(height: 16),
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
                      ],
                      const SizedBox(height: 16),
                      _kartuRiwayat(),
                    ],
                  ),
                ),
    );
  }

  Widget _kartuKuis() {
    final judul = (_quiz?['judul'] ?? 'Kuis Harian') as String;
    final deskripsi = (_quiz?['deskripsi'] ?? '') as String;
    final koinReward = (_quiz?['koin_reward'] ?? 0) as num;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Kuis Hari Ini',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: LivoraTheme.teksSekunder),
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
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: LivoraTheme.teks),
            ),
            if (deskripsi.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                deskripsi,
                style: const TextStyle(fontSize: 13, color: LivoraTheme.teksSekunder, height: 1.5),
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
                  style: const TextStyle(fontSize: 13, color: LivoraTheme.hijauTua, height: 1.5),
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
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: LivoraTheme.hijauTua,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                (p['pertanyaan'] ?? '') as String,
                style: const TextStyle(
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
                              style: const TextStyle(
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
          ? const Text(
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
                                ((item['quiz'] ?? const {})['judul'] ?? 'Kuis') as String,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: LivoraTheme.teks,
                                ),
                              ),
                              Text(
                                formatTanggalWaktu(item['created_at'] as String?),
                                style: const TextStyle(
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
                          warna: item['lulus'] == true ? LivoraTheme.hijau : LivoraTheme.peringatan,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
