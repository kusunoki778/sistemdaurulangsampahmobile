import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';

/// Layar Top Up Koin: pilih nominal → buka Midtrans Snap → lihat status.
class TopUpScreen extends StatefulWidget {
  const TopUpScreen({super.key});

  @override
  State<TopUpScreen> createState() => _TopUpScreenState();
}

class _TopUpScreenState extends State<TopUpScreen> {
  final _nominalCtrl = TextEditingController();
  List<int> _nominalPredefinisi = [];
  bool _memuat = true;
  bool _sedangMembuatOrder = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muatPengaturan();
  }

  Future<void> _muatPengaturan() async {
    // Pengaturan minimal dan contoh nominal
    _nominalPredefinisi = [10000, 25000, 50000, 100000, 250000];
    setState(() => _memuat = false);
  }

  Future<void> _buatOrder(double nominal) async {
    if (nominal < 10000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nominal minimal Rp 10.000')),
      );
      return;
    }

    setState(() => _sedangMembuatOrder = true);

    try {
      final respons = await ApiClient.post(
        '/top-up',
        body: {'nominal_rupiah': nominal},
      );

      if (!mounted) return;

      final snapToken = respons['data']?['snap_token'];
      final redirectUrl = respons['data']?['redirect_url'];
      final topUpId = respons['data']?['top_up']?['id'];

      if (snapToken == null || redirectUrl == null) {
        throw ApiException(500, 'Token Snap tidak diterima dari server');
      }

      // Buka Midtrans Snap
      if (await canLaunchUrl(Uri.parse(redirectUrl))) {
        await launchUrl(redirectUrl, mode: LaunchMode.externalApplication);

        // Setelah user kembali, check status
        if (mounted) {
          Future.delayed(const Duration(seconds: 2), () {
            _cekStatusOrder(topUpId ?? 0);
          });
        }
      } else {
        throw ApiException(500, 'Tidak dapat membuka halaman pembayaran');
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: LivoraTheme.bahaya,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sedangMembuatOrder = false);
    }
  }

  Future<void> _cekStatusOrder(int topUpId) async {
    if (topUpId <= 0) return;

    try {
      final respons = await ApiClient.get('/top-up/$topUpId');
      final status = respons['data']?['status'];

      if (mounted) {
        if (status == 'paid') {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Top-up berhasil! Koin sudah masuk.'),
              backgroundColor: Color(0xff16a34a),
            ),
          );
          _nominalCtrl.clear();
        } else if (status == 'pending') {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Pembayaran masih menunggu verifikasi.')),
          );
        }
      }
    } on ApiException {
      // Abaikan error pada polling status
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Top Up Koin')),
      body: _memuat
          ? const Memuat()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Info
                  Card(
                    color: LivoraTheme.hijauMuda,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tambah Koin Anda',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: LivoraTheme.hijau,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Isi saldo koin Livora dengan nominal Rp minimal 10.000. Pembayaran diproses melalui Midtrans dengan berbagai metode.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.5,
                              color: LivoraTheme.hijauTua,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Nominal Predefinisi
                  const Text(
                    'Pilih Nominal:',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: LivoraTheme.teks,
                    ),
                  ),
                  const SizedBox(height: 10),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    children: _nominalPredefinisi
                        .map(
                          (nominal) => GestureDetector(
                            onTap: _sedangMembuatOrder
                                ? null
                                : () => _buatOrder(nominal.toDouble()),
                            child: Container(
                              decoration: BoxDecoration(
                                color: LivoraTheme.hijauMuda,
                                borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
                                border: Border.all(
                                  color: LivoraTheme.hijau,
                                  width: 1.5,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    formatRupiah(nominal),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15.5,
                                      color: LivoraTheme.hijau,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '≈ ${formatKoin(nominal / 10)} koin',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: LivoraTheme.hijauTua,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 24),

                  // Custom nominal
                  const Text(
                    'Atau Isi Nominal Lain:',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: LivoraTheme.teks,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _nominalCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'Contoh: 15000',
                      prefixText: 'Rp ',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(LivoraTheme.radiusKecil),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: LivoraTheme.hijau,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: _sedangMembuatOrder
                          ? null
                          : () {
                              final nominal = double.tryParse(_nominalCtrl.text.replaceAll('.', ''));
                              if (nominal != null && nominal >= 10000) {
                                _buatOrder(nominal);
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Nominal tidak valid'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            },
                      child: _sedangMembuatOrder
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(Colors.white),
                              ),
                            )
                          : const Text(
                              'Lanjut ke Pembayaran',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Catatan
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(LivoraTheme.radiusKecil),
                    ),
                    child: const Text(
                      'Pembayaran diproses melalui Midtrans Sandbox (simulasi). Gunakan kartu test: 4811 1111 1111 1114',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.blue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  @override
  void dispose() {
    _nominalCtrl.dispose();
    super.dispose();
  }
}
