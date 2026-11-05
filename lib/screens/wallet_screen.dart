import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';

/// Wallet: saldo koin + mutasi riwayat + riwayat top-up.
class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  int _tab = 0; // 0: saldo, 1: mutasi, 2: top-up
  Map<String, dynamic>? _wallet;
  List<dynamic> _mutasi = [];
  List<dynamic> _topUp = [];
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muatData();
  }

  Future<void> _muatData() async {
    setState(() => _memuat = true);
    try {
      final respons1 = await ApiClient.get('/wallet');
      final respons2 = await ApiClient.get('/transaksi-koin');
      final respons3 = await ApiClient.get('/top-up');

      if (!mounted) return;

      setState(() {
        _wallet = respons1['data'] ?? {};
        _mutasi = respons2['data']?['data'] ?? [];
        _topUp = respons3['data']?['data'] ?? [];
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Wallet')),
      body: _memuat
          ? const Memuat()
          : _galat != null
              ? TampilanGalat(pesan: _galat!, onCobaLagi: _muatData)
              : SingleChildScrollView(
                  child: Column(
                    children: [
                      _kartuSaldo(),
                      _tabBar(),
                      _kontenTab(),
                    ],
                  ),
                ),
    );
  }

  Widget _kartuSaldo() {
    final saldo = _wallet?['saldo_koin'] ?? 0;
    final ditahan = _wallet?['koin_ditahan'] ?? 0;
    final tersedia = _wallet?['saldo_tersedia'] ?? 0;

    return Container(
      color: LivoraTheme.hijau,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Saldo Koin Anda',
            style: TextStyle(
              fontSize: 13.5,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            formatKoin(saldo),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tersedia: ${formatKoin(tersedia)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Ditahan: ${formatKoin(ditahan)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tabBar() {
    return Material(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            _tabItem('Mutasi', 0),
            const SizedBox(width: 16),
            _tabItem('Top Up', 1),
          ],
        ),
      ),
    );
  }

  Widget _tabItem(String label, int tabIndex) {
    final active = _tab == tabIndex;
    return GestureDetector(
      onTap: () => setState(() => _tab = tabIndex),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: active ? LivoraTheme.hijau : LivoraTheme.hijauMuda,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : LivoraTheme.hijau,
          ),
        ),
      ),
    );
  }

  Widget _kontenTab() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: _tab == 0 ? _tabMutasi() : _tabTopUp(),
    );
  }

  Widget _tabMutasi() {
    if (_mutasi.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text('Belum ada riwayat transaksi koin.'),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _mutasi.length,
      itemBuilder: (_, i) {
        final item = _mutasi[i] as Map<String, dynamic>;
        final tipe = item['tipe'] ?? '';
        final jumlah = item['jumlah_koin'] ?? 0;
        final isMasuk = tipe == 'masuk';

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isMasuk ? LivoraTheme.hijauMuda : Colors.redAccent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(LivoraTheme.radiusKecil),
              ),
              child: Icon(
                isMasuk ? Icons.arrow_downward : Icons.arrow_upward,
                color: isMasuk ? LivoraTheme.hijau : Colors.redAccent,
                size: 20,
              ),
            ),
            title: Text(
              item['keterangan'] ?? 'Transaksi',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            subtitle: Text(
              formatTanggal(item['created_at']),
              style: const TextStyle(fontSize: 11.5),
            ),
            trailing: Text(
              '${isMasuk ? '+' : '-'} ${formatKoin(jumlah)}',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: isMasuk ? LivoraTheme.hijau : Colors.redAccent,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _tabTopUp() {
    if (_topUp.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text('Belum ada riwayat top-up.'),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _topUp.length,
      itemBuilder: (_, i) {
        final item = _topUp[i] as Map<String, dynamic>;
        final status = item['status'] ?? '';
        final statusColor = _statusWarna(status);

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatRupiah(item['nominal_rupiah'] ?? 0),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item['order_id'] ?? '',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: LivoraTheme.teksPucat,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _labelStatus(status),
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
                Text(
                  '${formatKoin(item['koin_diterima'] ?? 0)} koin • ${formatTanggal(item['created_at'])}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: LivoraTheme.teksSekunder,
                  ),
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
      'paid' => LivoraTheme.hijau,
      'pending' => Colors.orange,
      'failed' => LivoraTheme.bahaya,
      'expired' => LivoraTheme.teksSekunder,
      _ => LivoraTheme.teksPucat,
    };
  }

  String _labelStatus(String status) {
    return switch (status) {
      'paid' => 'Berhasil',
      'pending' => 'Menunggu',
      'failed' => 'Gagal',
      'expired' => 'Kedaluwarsa',
      _ => status,
    };
  }
}
