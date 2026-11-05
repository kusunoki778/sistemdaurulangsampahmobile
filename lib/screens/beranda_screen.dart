import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/sesi.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import 'chat_screen.dart';
import 'kuis_screen.dart';
import 'misi_screen.dart';
import 'topup_screen.dart';
import 'wallet_screen.dart';

/// Beranda: sapaan, saldo koin (desimal 2), stat dampak, dan aksi cepat.
class BerandaScreen extends StatefulWidget {
  const BerandaScreen({super.key, required this.pindahTab});

  /// Dipakai agar aksi cepat bisa memindahkan tab di HomeShell.
  final void Function(int) pindahTab;

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  Map<String, dynamic>? _user;
  Map<String, dynamic>? _wallet;
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muatUlang();
  }

  Future<void> _muatUlang() async {
    setState(() {
      _memuat = _user == null;
      _galat = null;
    });

    try {
      final hasil = await Future.wait([
        ApiClient.get('/auth/me'),
        ApiClient.get('/wallet'),
      ]);
      if (!mounted) return;
      setState(() {
        _user = (hasil[0]['data']?['user'] ?? const {}) as Map<String, dynamic>;
        _wallet = (hasil[1]['data'] ?? const {}) as Map<String, dynamic>;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: LivoraTheme.hijau,
                borderRadius: BorderRadius.circular(LivoraTheme.radiusKecil),
              ),
              child: const Icon(Icons.recycling, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            const Text('Livora'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _muatUlang,
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: _memuat
          ? const Memuat()
          : _galat != null
              ? TampilanGalat(pesan: _galat!, onCobaLagi: _muatUlang)
              : RefreshIndicator(
                  onRefresh: _muatUlang,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _kartuSaldo(),
                      const SizedBox(height: 16),
                      _statDampak(),
                      const SizedBox(height: 16),
                      _aksiCepat(),
                    ],
                  ),
                ),
    );
  }

  Widget _kartuSaldo() {
    final nama = (_user?['name'] ?? 'Member') as String;
    final saldo = (_wallet?['saldo_koin'] ?? 0) as num;
    final tersedia = (_wallet?['saldo_tersedia'] ?? 0) as num;
    final ditahan = (_wallet?['koin_ditahan'] ?? 0) as num;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: LivoraTheme.hijau,
        borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Halo, $nama',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Saldo Koin',
            style: TextStyle(fontSize: 12, color: Colors.white70),
          ),
          const SizedBox(height: 2),
          Text(
            formatKoin(saldo),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _infoKecil('Tersedia', formatKoin(tersedia)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _infoKecil('Ditahan', formatKoin(ditahan)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoKecil(String label, String nilai) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(LivoraTheme.radiusKecil),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.8)),
          ),
          Text(
            nilai,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statDampak() {
    final totalKoin = (_wallet?['total_koin_diperoleh'] ?? 0) as num;
    final totalKg = (_wallet?['total_sampah_kg'] ?? 0) as num;
    final member = (_wallet?['status_member'] ?? 'Bronze') as String;

    return KartuSection(
      judul: 'Statistik Dampak',
      child: Row(
        children: [
          Expanded(
            child: _itemStat(
              Icons.delete_outline,
              'Sampah Terkumpul',
              formatBerat(totalKg),
            ),
          ),
          Container(width: 1, height: 44, color: LivoraTheme.garis),
          Expanded(
            child: _itemStat(
              Icons.stars_outlined,
              'Total Koin',
              formatKoin(totalKoin),
            ),
          ),
          Container(width: 1, height: 44, color: LivoraTheme.garis),
          Expanded(
            child: _itemStat(
              Icons.verified_outlined,
              'Status Member',
              member,
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemStat(IconData ikon, String label, String nilai) {
    return Column(
      children: [
        Icon(ikon, size: 22, color: LivoraTheme.hijau),
        const SizedBox(height: 6),
        Text(
          nilai,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: LivoraTheme.teks,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, color: LivoraTheme.teksSekunder),
        ),
      ],
    );
  }

  Widget _aksiCepat() {
    return KartuSection(
      judul: 'Aksi Cepat',
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.9,
        children: [
          _tombolAksi(
            Icons.receipt_long_outlined,
            'Setor Sampah',
            'Pindai QR di titik Livora',
            () => widget.pindahTab(1),
          ),
          _tombolAksi(
            Icons.quiz_outlined,
            'Kuis Harian',
            'Jawab dan dapatkan koin',
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const KuisScreen()),
            ),
          ),
          _tombolAksi(
            Icons.flag_outlined,
            'Misi',
            'Selesaikan target, klaim koin',
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MisiScreen()),
            ),
          ),
          _tombolAksi(
            Icons.card_giftcard_outlined,
            'Tukar Reward',
            'Lihat katalog reward',
            () => widget.pindahTab(2),
          ),
          _tombolAksi(
            Icons.wallet_outlined,
            'Wallet',
            'Lihat saldo & mutasi',
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const WalletScreen()),
            ),
          ),
          _tombolAksi(
            Icons.trending_up_outlined,
            'Top Up',
            'Tambah koin dengan uang',
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TopUpScreen()),
            ),
          ),
          _tombolAksi(
            Icons.chat_outlined,
            'Chat Livora',
            'Tanya tentang layanan kami',
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChatScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tombolAksi(IconData ikon, String judul, String deskripsi, VoidCallback onTap) {
    return Material(
      color: LivoraTheme.hijauMuda,
      borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(ikon, size: 22, color: LivoraTheme.hijauTua),
              const SizedBox(height: 6),
              Text(
                judul,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: LivoraTheme.teks,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                deskripsi,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10.5, color: LivoraTheme.teksSekunder),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
