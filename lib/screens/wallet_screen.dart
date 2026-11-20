import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';

/// Dompet: saldo koin, koin yang ditahan, dan mutasi koin member.
class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  Map<String, dynamic>? _wallet;
  List<dynamic> _mutasi = [];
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

      if (!mounted) return;

      setState(() {
        _wallet = respons1['data'] ?? {};
        _mutasi = respons2['data']?['data'] ?? [];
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
      appBar: AppBar(title: const Text('Dompet')),
      body: _memuat
          ? const BarisSkeleton(jumlahBaris: 4)
          : _galat != null
          ? TampilanGalat(pesan: _galat!, onCobaLagi: _muatData)
          : RefreshIndicator(
              onRefresh: _muatData,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  _kartuSaldo(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                    child: Text(
                      'Riwayat Koin',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: LivoraTheme.teks,
                      ),
                    ),
                  ),
                  if (_mutasi.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        'Belum ada riwayat transaksi koin.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: LivoraTheme.teksPucat),
                      ),
                    )
                  else
                    ..._mutasi.map(
                      (e) => _itemMutasi((e as Map<String, dynamic>)),
                    ),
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
      color: LivoraTheme.hijauTombol,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Saldo Koin Kamu',
            style: TextStyle(fontSize: 13.5, color: Colors.white70),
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
          const SizedBox(height: 12),
          Text(
            'Koin tersedia: ${formatKoin(tersedia)}',
            style: const TextStyle(fontSize: 12, color: Colors.white70),
          ),
          const SizedBox(height: 4),
          Text(
            'Koin ditahan: ${formatKoin(ditahan)}',
            style: const TextStyle(fontSize: 12, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _itemMutasi(Map<String, dynamic> item) {
    final tipe = item['tipe'] ?? '';
    final jumlah = item['jumlah_koin'] ?? 0;
    final isMasuk = tipe == 'masuk';

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: ListTile(
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: isMasuk
                ? LivoraTheme.hijauMuda
                : Colors.redAccent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(LivoraTheme.radiusKecil),
          ),
          child: Icon(
            isMasuk ? Icons.arrow_downward : Icons.arrow_upward,
            color: isMasuk ? LivoraTheme.hijauTombol : Colors.redAccent,
            size: 20,
          ),
        ),
        title: Text(
          item['keterangan'] ?? 'Transaksi',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        subtitle: Text(
          formatTanggal(item['created_at']),
          style: const TextStyle(fontSize: 11.5),
        ),
        trailing: Text(
          '${isMasuk ? '+' : '-'} ${formatKoin(jumlah)}',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: isMasuk ? LivoraTheme.hijauTombol : Colors.redAccent,
          ),
        ),
      ),
    );
  }
}
