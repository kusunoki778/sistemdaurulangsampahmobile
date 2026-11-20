import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/sesi.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import '../widgets/ui_sukses.dart';

/// Misi: daftar misi aktif -> progress -> klaim hadiah koin.
class MisiScreen extends StatefulWidget {
  const MisiScreen({super.key});

  @override
  State<MisiScreen> createState() => _MisiScreenState();
}

class _MisiScreenState extends State<MisiScreen> {
  List<dynamic> _misi = const [];
  bool _memuat = true;
  final Set<int> _sedangKlaim = {};
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muatUlang();
  }

  Future<void> _muatUlang() async {
    setState(() {
      _memuat = _misi.isEmpty;
      _galat = null;
    });

    try {
      final respons = await ApiClient.get('/missions');
      if (!mounted) return;
      setState(() {
        _misi = (respons['data'] ?? const []) as List<dynamic>;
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

  Future<void> _klaim(Map<String, dynamic> misi) async {
    final id = misi['id'] as int;
    final koin = numDari(misi['koin_reward']);

    // Semua misi, termasuk Login Harian, diklaim lewat endpoint yang sama.
    // Server yang menentukan boleh atau tidaknya klaim berdasarkan kolom
    // terakhir_klaim_tanggal pada mission_progress.
    final jalur = '/missions/$id/claim';

    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Klaim hadiah misi?'),
        content: Text(
          'Kamu akan menerima +${formatKoin(koin)} koin dari misi "${misi['judul']}".',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Klaim'),
          ),
        ],
      ),
    );

    if (konfirmasi != true || !mounted) return;

    setState(() => _sedangKlaim.add(id));
    try {
      final respons = await ApiClient.post(jalur);
      if (!mounted) return;
      final pesan =
          (respons['message'] ?? 'Hadiah misi sudah diterima.') as String;
      hapticSukses();
      tampilkanSuksesKonfeti(
        context,
        judul: 'Hadiah Misi Diterima',
        penjelas: pesan,
      );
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
      if (mounted) setState(() => _sedangKlaim.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Misi')),
      body: _memuat
          ? const BarisSkeleton(jumlahBaris: 3)
          : _galat != null
          ? TampilanGalat(pesan: _galat!, onCobaLagi: _muatUlang)
          : RefreshIndicator(
              onRefresh: _muatUlang,
              child: _misi.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 120),
                        TampilanKosong(
                          ikon: Icons.flag_outlined,
                          pesan: 'Belum ada misi tersedia saat ini.',
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _misi.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, indeks) =>
                          _kartuMisi(_misi[indeks] as Map<String, dynamic>),
                    ),
            ),
    );
  }

  Widget _kartuMisi(Map<String, dynamic> misi) {
    final id = misi['id'] as int;
    final target = numDari(misi['target_jumlah']);
    final progress = numDari(misi['progress']);
    final koin = numDari(misi['koin_reward']);
    final status = (misi['status'] ?? 'ongoing') as String;
    final bisaKlaim = misi['can_claim'] == true;
    final selesai = misi['is_completed'] == true;
    final sedangKlaim = _sedangKlaim.contains(id);

    final persen = target > 0 ? (progress / target).clamp(0.0, 1.0) : 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    (misi['judul'] ?? '-') as String,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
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
            const SizedBox(height: 4),
            Text(
              (misi['deskripsi'] ?? '') as String,
              style: TextStyle(
                fontSize: 13,
                color: LivoraTheme.teksSekunder,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Kemajuan ${_tampilAngka(progress)} dari ${_tampilAngka(target)}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: LivoraTheme.teksSekunder,
                  ),
                ),
                ChipStatus(
                  label: status == 'claimed'
                      ? 'Sudah Diambil'
                      : selesai
                      ? 'Selesai'
                      : 'Sedang Berjalan',
                  warna: warnaStatus(status),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(LivoraTheme.radiusKecil),
              child: LinearProgressIndicator(
                value: persen,
                minHeight: 8,
                backgroundColor: LivoraTheme.garis,
                valueColor: AlwaysStoppedAnimation(LivoraTheme.hijau),
              ),
            ),
            if (bisaKlaim) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: sedangKlaim ? null : () => _klaim(misi),
                  child: sedangKlaim
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Klaim Hadiah'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _tampilAngka(num nilai) => nilai == nilai.roundToDouble()
      ? nilai.round().toString()
      : formatKoin(nilai);
}
