import 'package:flutter/material.dart';
import 'package:livora_mobile/core/api_client.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import '../widgets/ui_sukses.dart';
import 'tukar_saldo_sheet.dart';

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
  double _saldoTersedia = 0;
  String? _galat;

  bool get _hadiahSaldo => _reward?['tipe'] == 'saldo_digital';

  String _tipeHadiah(dynamic tipe) {
    return switch (tipe) {
      'barang' => 'Hadiah Fisik',
      'voucher' => 'Voucher',
      'saldo_digital' => 'Saldo Digital',
      _ => 'Hadiah',
    };
  }

  @override
  void initState() {
    super.initState();
    _muatReward();
  }

  Future<void> _muatReward() async {
    setState(() => _memuat = true);
    try {
      final hasil = await Future.wait([
        ApiClient.get('/rewards/${widget.rewardId}'),
        ApiClient.get('/wallet'),
      ]);
      if (!mounted) return;
      setState(() {
        _reward = (hasil[0]['data'] ?? {}) as Map<String, dynamic>;
        _saldoTersedia = numDari(
          (hasil[1]['data'] as Map?)?['saldo_tersedia'] ?? 0,
        );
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

  Future<void> _bukaTukarSaldo() async {
    final sukses = await TukarSaldoSheet.tampilkan(context, _saldoTersedia);
    if (sukses && mounted) _muatReward();
  }

  Future<void> _tukar() async {
    final reward = _reward;
    if (reward == null) return;

    final lanjut = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final nama = reward['nama_reward'] ?? 'reward';
        final koin = formatKoin(reward['koin_dibutuhkan'] ?? 0);
        final stok = numDari(reward['stok']).toInt();

        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: LivoraTheme.hijauMuda,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.card_giftcard_rounded,
                        color: LivoraTheme.hijau,
                        size: 23,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Ajukan tukar reward ini?',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: LivoraTheme.teks,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  '"$nama" akan ditukar dengan $koin koin. Koin ditahan '
                  'sampai kamu mengambil hadiah di lokasi Livora.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.55,
                    color: LivoraTheme.teksSekunder,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: LivoraTheme.hijauMuda,
                    borderRadius: BorderRadius.circular(
                      LivoraTheme.radiusSedang,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.stars_rounded,
                        size: 18,
                        color: LivoraTheme.hijau,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$koin koin',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: LivoraTheme.hijauTua,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        stok >= 999 ? 'Stok tersedia' : 'Sisa stok $stok',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: LivoraTheme.teksSekunder,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Ya, Tukar'),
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

    // Batal / tutup dialog tidak boleh melanjutkan penukaran.
    if (lanjut != true || !mounted) return;

    setState(() => _menukar = true);
    try {
      final respons = await ApiClient.post(
        '/permintaan-reward',
        body: {'reward_id': reward['id']},
      );
      if (!mounted) return;

      final permintaan = respons['data']?['permintaan'];
      final pesan = respons['message'] ?? 'Permintaan tukar sudah dikirim.';

      if (mounted) {
        hapticSukses();
        // Panggil sebelum pop dengan context layar detail, overlay root
        // tetap hidup sehingga konfeti tetap tampil setelah layar tertutup.
        tampilkanSuksesKonfeti(
          context,
          judul: 'Permintaan Tukar Terkirim',
          penjelas: '$pesan Buka kupon di halaman Reward untuk melihat kode klaim.',
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(pesan), backgroundColor: LivoraTheme.hijauTombol),
        );
        Navigator.pop(context, permintaan);
      }
    } on ApiException catch (e) {
      if (mounted) {
        hapticGagal();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: LivoraTheme.bahaya,
          ),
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
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: LivoraTheme.hijauMuda,
                      borderRadius: BorderRadius.circular(
                        LivoraTheme.radiusSedang,
                      ),
                    ),
                    child: _reward!['gambar'] != null
                        ? Image.network(
                            _reward!['gambar'],
                            fit: BoxFit.contain,
                            errorBuilder: (ctx, err, trace) => Icon(
                              Icons.card_giftcard,
                              size: 64,
                              color: LivoraTheme.hijau,
                            ),
                          )
                        : Icon(
                            Icons.card_giftcard,
                            size: 64,
                            color: LivoraTheme.hijau,
                          ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _reward!['nama_reward'] ?? 'Reward',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: LivoraTheme.teks,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _reward!['deskripsi'] ?? '',
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.6,
                      color: LivoraTheme.teksSekunder,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: _hadiahSaldo
                          ? Text(
                              'Tukar koin sesuai kebutuhanmu, minimal 100 koin '
                              '(Rp 10.000). Dana dikirim ke e-wallet pilihanmu '
                              'lewat halaman Dompet.',
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.5,
                                color: LivoraTheme.teksSekunder,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Harga:',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: LivoraTheme.teksSekunder,
                                  ),
                                ),
                                Text(
                                  '${formatKoin(_reward!['koin_dibutuhkan'] ?? 0)} koin',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: LivoraTheme.hijauTombol,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (!_hadiahSaldo)
                    Text(
                      'Tipe: ${_tipeHadiah(_reward!['tipe'])}',
                      style: TextStyle(
                        fontSize: 13,
                        color: LivoraTheme.teksSekunder,
                      ),
                    ),
                  if (_reward!['tipe'] == 'saldo_digital')
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Saldo dikirim ke e-wallet pilihanmu setelah '
                        'diverifikasi petugas.',
                        style: TextStyle(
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
                        backgroundColor: LivoraTheme.hijauTombol,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: _menukar
                          ? null
                          : (_hadiahSaldo ? _bukaTukarSaldo : _tukar),
                      child: _menukar
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(
                                  Colors.white,
                                ),
                              ),
                            )
                          : Text(
                              _hadiahSaldo
                                  ? 'Tukar Koin ke Saldo Digital'
                                  : 'Tukar Reward',
                              style: const TextStyle(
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
