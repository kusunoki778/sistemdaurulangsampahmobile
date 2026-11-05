import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Tab Reward - placeholder untuk Fase F (katalog, tukar, kupon, wallet).
class RewardScreen extends StatelessWidget {
  const RewardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reward')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: LivoraTheme.hijauMuda,
                  borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
                ),
                child: const Icon(Icons.card_giftcard, size: 36, color: LivoraTheme.hijau),
              ),
              const SizedBox(height: 16),
              const Text(
                'Segera Hadir',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: LivoraTheme.teks,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Katalog reward, penukaran koin, kartu kupon dengan QR, '
                'dan riwayat wallet akan tersedia di pembaruan berikutnya.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.6,
                  color: LivoraTheme.teksSekunder,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
