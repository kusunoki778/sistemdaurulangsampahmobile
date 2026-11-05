import 'package:flutter/material.dart';
import 'package:livora_mobile/core/api_client.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';

/// Detail reward tunggal + tombol tukar.
class RewardDetailScreen extends StatefulWidget {
  final int rewardId;

  const RewardDetailScreen({super.key, required this.rewardId});

  @override
  State<RewardDetailScreen> createState() => _RewardDetailScreenState();
}

class _RewardDetailScreenState extends State<RewardDetailScreen> {
  Map<String, dynamic>? _reward;
  bool _memuat = true;
  bool _menukar = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muatReward();
  }

  Future<void> _muatReward() async {
    setState(() => _memuat = true);
    try {
      final respons = await ApiClient.get('/rewards/${widget.rewardId}');
      if (!mounted) return;
      setState(() {
        _reward = (respons['data'] ?? {}) as Map<String, dynamic>;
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

  Future<void> _tukar() async {
    final reward = _reward;
    if (reward == null) return;

    final hasil = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tukar Reward?'),
        content: Text(
          'Tukar ${reward['nama'] ?? 'reward'} dengan ${formatKoin(reward['koin_dibutuhkan'] ?? 0)} koin?\n\n'
          'Koin akan ditahan sampai Anda mengambil reward di Livora.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tukar'),
          ),
        ],
      ),
    );

    setState(() => _menukar = true);
    try {
      final respons = await ApiClient.post(
        '/permintaan-reward',
        body: {'reward_id': reward['id']},
      );
      if (!mounted) return;

      final permintaan = respons['data']?['permintaan'];
      final pesan = respons['message'] ?? 'Reward berhasil ditukar.';

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(pesan),
            backgroundColor: LivoraTheme.hijau,
          ),
        );
        Navigator.pop(context, permintaan);
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: LivoraTheme.bahaya),
        );
      }
    } finally {
      if (mounted) setState(() => _menukar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Reward')),
      body: _memuat
          ? const Memuat()
          : _galat != null
              ? TampilanGalat(pesan: _galat!, onCobaLagi: _muatReward)
              : _reward == null
                  ? const Center(child: Text('Reward tidak ditemukan'))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Gambar reward
                          Container(
                            width: double.infinity,
                            height: 200,
                            decoration: BoxDecoration(
                              color: LivoraTheme.hijauMuda,
                              borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
                            ),
                            child: _reward!['gambar'] != null
                                ? Image.network(
                                    _reward!['gambar'],
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.card_giftcard,
                                      size: 64,
                                      color: LivoraTheme.hijau,
                                    ),
                                  )
                                : const Icon(
                                    Icons.card_giftcard,
                                    size: 64,
                                    color: LivoraTheme.hijau,
                                  ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            _reward!['nama'] ?? 'Reward',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: LivoraTheme.teks,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _reward!['deskripsi'] ?? '',
                            style: const TextStyle(
                              fontSize: 13.5,
                              height: 1.6,
                              color: LivoraTheme.teksSekunder,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Harga:',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: LivoraTheme.teksSekunder,
                                    ),
                                  ),
                                  Text(
                                    formatKoin(_reward!['koin_dibutuhkan'] ?? 0),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: LivoraTheme.hijau,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Tipe: ${(_reward!['tipe'] == 'barang' ? 'Hadiah Fisik' : 'Digital')}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: LivoraTheme.teksSekunder,
                            ),
                          ),
                          if (_reward!['tipe'] == 'digital')
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'Akan ditransfer ke ${_reward!['jenis_digital'] ?? 'e-wallet'} Anda setelah diverifikasi admin.',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: LivoraTheme.teksPucat,
                                ),
                              ),
                            ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: LivoraTheme.hijau,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              onPressed: _menukar ? null : _tukar,
                              child: _menukar
                                  ? const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation(Colors.white),
                                      ),
                                    )
                                  : const Text(
                                      'Tukar Reward',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
    );
  }
}
