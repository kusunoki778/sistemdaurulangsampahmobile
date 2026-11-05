import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';

/// Scan QR reward + konfirmasi pengambilan (LIVORA-REWARD: prefix).
class ScanKonfirmasiRewardScreen extends StatefulWidget {
  const ScanKonfirmasiRewardScreen({super.key});

  @override
  State<ScanKonfirmasiRewardScreen> createState() => _ScanKonfirmasiRewardScreenState();
}

class _ScanKonfirmasiRewardScreenState extends State<ScanKonfirmasiRewardScreen> {
  final MobileScannerController _scanner = MobileScannerController();
  String? _token;
  bool _sedangKonfirmasi = false;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  Future<void> _pindaiDiperoleh(Barcode barcode) async {
    final qr = barcode.rawValue;
    if (qr == null || !qr.startsWith('LIVORA-REWARD:')) return;

    await _scanner.stop();

    final token = qr.replaceFirst('LIVORA-REWARD:', '');
    setState(() => _token = token);

    await _verifyAndConfirm(token);
  }

  Future<void> _verifyAndConfirm(String token) async {
    setState(() => _sedangKonfirmasi = true);

    try {
      // Step 1: Verifikasi token & ambil detail reward
      final respons1 = await ApiClient.post(
        '/permintaan-reward/scan',
        body: {'token': token},
      );

      if (!mounted) return;

      final permintaan = respons1['data']?['permintaan'];
      final expiresIn = respons1['data']?['expires_in'] ?? 0;

      // Tampilkan konfirmasi dialog
      final yakin = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Konfirmasi Pengambilan Reward'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reward: ${permintaan['reward']?['nama'] ?? 'Reward'}'),
              const SizedBox(height: 8),
              Text(
                'Berlaku ${expiresIn > 0 ? 'dalam ${expiresIn} detik' : 'kadaluarsa'}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: LivoraTheme.hijau),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Ambil Reward'),
            ),
          ],
        ),
      );

      if (!mounted) return;

      if (yakin == true) {
        // Step 2: Konfirmasi pengambilan
        await ApiClient.post(
          '/permintaan-reward/konfirmasi',
          body: {'token': token},
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pengambilan reward berhasil dikonfirmasi.'),
              backgroundColor: Color(0xff16a34a),
            ),
          );
          Navigator.pop(context, true);
        }
      } else {
        await _scanner.start();
        setState(() => _sedangKonfirmasi = false);
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: LivoraTheme.bahaya,
          ),
        );
        await _scanner.start();
      }
      setState(() => _sedangKonfirmasi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ambil Reward')),
      body: _sedangKonfirmasi
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Sedang memverifikasi...'),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: MobileScanner(
                    controller: _scanner,
                    onDetect: (capture) {
                      final List<Barcode> barcodes = capture.barcodes;
                      for (final barcode in barcodes) {
                        if (_token == null) {
                          _pindaiDiperoleh(barcode);
                        }
                      }
                    },
                    errorBuilder: (context, error) => Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(error?.toString() ?? 'Kamera tidak tersedia'),
                    ),
                  ),
                ),
                Container(
                  color: Colors.black87,
                  padding: const EdgeInsets.all(16),
                  child: const Text(
                    'Arahkan kamera ke QR reward Anda',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
