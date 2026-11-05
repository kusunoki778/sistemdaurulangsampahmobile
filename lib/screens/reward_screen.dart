import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import 'reward_detail_screen.dart';

/// Tab Reward - katalog reward + riwayat penukaran.
class RewardScreen extends StatefulWidget {
  const RewardScreen({super.key});

  @override
  State<RewardScreen> createState() => _RewardScreenState();
}

class _RewardScreenState extends State<RewardScreen> {
  int _tab = 0; // 0: katalog, 1: riwayat
  List<dynamic> _katalog = [];
  List<dynamic> _riwayat = [];
  bool _memuat = true;
  bool _muatRiwayat = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muatKatalog();
  }

  Future<void> _muatKatalog() async {
    setState(() => _memuat = true);
    try {
      final respons = await ApiClient.get('/rewards');
      if (!mounted) return;
      setState(() {
        _katalog = respons['data'] ?? [];
        _memuat = false;
        _galat = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = e.message;
        _memuat = false;
      });
    }
  }

  Future<void> _loadRiwayat() async {
    setState(() => _muatRiwayat = true);
    try {
      final respons = await ApiClient.get('/permintaan-reward');
      if (!mounted) return;
      setState(() {
        _riwayat = respons['data']?['data'] ?? [];
        _muatRiwayat = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
      setState(() => _muatRiwayat = false);
    }
  }

  Future<void> _lihatDetail(int rewardId) async {
    final hasil = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(
        builder: (_) => RewardDetailScreen(rewardId: rewardId),
      ),
    );

    if (hasil != null) {
      _loadRiwayat();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reward')),
      body: Column(
        children: [
          // Tab: Katalog / Riwayat
          Material(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _tab = 0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: _tab == 0 ? LivoraTheme.hijau : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Text(
                          'Katalog',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _tab == 0 ? LivoraTheme.hijau : LivoraTheme.teksSekunder,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _tab = 1);
                        _loadRiwayat();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: _tab == 1 ? LivoraTheme.hijau : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Text(
                          'Riwayat',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _tab == 1 ? LivoraTheme.hijau : LivoraTheme.teksSekunder,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 0),
          // Konten tab
          Expanded(
            child: _tab == 0 ? _tabKatalog() : _tabRiwayat(),
          ),
        ],
      ),
    );
  }

  Widget _tabKatalog() {
    if (_memuat) return const Memuat();
    if (_galat != null) {
      return TampilanGalat(
        pesan: _galat!,
        onCobaLagi: _muatKatalog,
      );
    }
    if (_katalog.isEmpty) {
      return const Center(
        child: Text('Belum ada reward tersedia.'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _katalog.length,
      itemBuilder: (_, i) {
        final reward = _katalog[i] as Map<String, dynamic>;
        return GestureDetector(
          onTap: () => _lihatDetail(reward['id']),
          child: Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: LivoraTheme.hijauMuda,
                    borderRadius: BorderRadius.circular(LivoraTheme.radiusKecil),
                  ),
                  margin: const EdgeInsets.all(12),
                  child: reward['gambar'] != null
                      ? Image.network(
                          reward['gambar'],
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.card_giftcard,
                            color: LivoraTheme.hijau,
                          ),
                        )
                      : const Icon(
                          Icons.card_giftcard,
                          color: LivoraTheme.hijau,
                        ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reward['nama'] ?? 'Reward',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: LivoraTheme.teks,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          reward['tipe'] == 'barang' ? 'Hadiah Fisik' : 'Digital',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: LivoraTheme.teksPucat,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          formatKoin(reward['koin_dibutuhkan'] ?? 0),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: LivoraTheme.hijau,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Icon(Icons.chevron_right, color: LivoraTheme.teksPucat),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tabRiwayat() {
    if (_muatRiwayat) return const Memuat();
    if (_riwayat.isEmpty) {
      return const Center(
        child: Text('Belum ada riwayat penukaran reward.'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _riwayat.length,
      itemBuilder: (_, i) {
        final item = _riwayat[i] as Map<String, dynamic>;
        final status = item['status'] ?? '';
        final statusLabel = labelStatusReward(status);
        final statusColor = _statusWarna(status);

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        item['reward']?['nama'] ?? 'Reward',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: LivoraTheme.teks,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        statusLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Tukar: ${formatKoin(item['koin_ditukar'] ?? 0)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: LivoraTheme.teksSekunder,
                      ),
                    ),
                    Text(
                      formatTanggal(item['created_at']),
                      style: const TextStyle(
                        fontSize: 12,
                        color: LivoraTheme.teksPucat,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _statusWarna(String status) {
    return switch (status) {
      'siap_diambil' => LivoraTheme.hijau,
      'selesai' => LivoraTheme.hijau,
      'diproses' => Colors.orange,
      'ditolak' || 'gagal' || 'dibatalkan' => LivoraTheme.bahaya,
      'kedaluwarsa' => LivoraTheme.teksSekunder,
      _ => LivoraTheme.teksPucat,
    };
  }
}


