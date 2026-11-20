import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../core/theme.dart';
import 'konfirmasi_setor_screen.dart';

/// Pemindai QR sesi setor. Payload valid: LIVORA-SETOR:...
class ScanSetorScreen extends StatefulWidget {
  const ScanSetorScreen({super.key});

  @override
  State<ScanSetorScreen> createState() => _ScanSetorScreenState();
}

class _ScanSetorScreenState extends State<ScanSetorScreen> {
  final _controller = MobileScannerController();
  bool _selesai = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_selesai || !mounted) return;

    for (final barcode in capture.barcodes) {
      final nilai = barcode.rawValue ?? '';
      if (!nilai.startsWith('LIVORA-SETOR:')) continue;

      final token = nilai.replaceFirst('LIVORA-SETOR:', '').trim();
      if (token.isEmpty) continue;

      _selesai = true;
      _controller.stop();

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => KonfirmasiSetorScreen(token: token)),
      );
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pindai QR Setor')),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.no_photography_outlined,
                        size: 44,
                        color: LivoraTheme.peringatan,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Kamera tidak dapat diakses. Izinkan akses kamera di pengaturan, '
                        'atau gunakan input kode manual di tab Setor.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.5,
                          color: LivoraTheme.teksSekunder,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          // Bingkai bidik.
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 3),
                borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
              ),
            ),
          ),

          // Petunjuk.
          Positioned(
            left: 0,
            right: 0,
            bottom: 48,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
                ),
                child: const Text(
                  'Arahkan kamera ke QR yang ditampilkan admin',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
