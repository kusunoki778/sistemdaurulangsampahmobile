import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/sesi.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import '../widgets/ui_sukses.dart';
import 'konfirmasi_setor_screen.dart';
import 'scan_setor_screen.dart';
import 'struk_setor_screen.dart';

/// Tab Setor: tombol pindai QR, input token manual, dan riwayat transaksi.
class SetorScreen extends StatefulWidget {
  const SetorScreen({super.key});

  @override
  State<SetorScreen> createState() => _SetorScreenState();
}

class _SetorScreenState extends State<SetorScreen> {
  List<dynamic> _transaksi = const [];
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muatUlang();
  }

  Future<void> _muatUlang() async {
    setState(() {
      _memuat = _transaksi.isEmpty;
      _galat = null;
    });

    try {
      final respons = await ApiClient.get('/transaksi-setor');
      if (!mounted) return;
      setState(() {
        _transaksi = (respons['data']?['data'] ?? const []) as List<dynamic>;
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

  Future<void> _inputTokenManual() async {
    final token = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('Masukkan Kode Manual'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Masukkan kode dari QR jika kamera tidak bisa dipakai. '
                'Masukkan kode yang diberikan petugas.',
                style: TextStyle(fontSize: 13.5),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Kode Setor',
                  hintText: 'Contoh: A1B2C3',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Lanjut'),
            ),
          ],
        );
      },
    );

    if (token == null || token.isEmpty || !mounted) return;

    // Terima payload penuh atau token mentah.
    final tokenBersih = token.replaceFirst('LIVORA-SETOR:', '').trim();
    if (tokenBersih.isEmpty) {
      hapticGagal();
      tampilkanSnackbar(context, 'Kode tidak valid.', galat: true);
      return;
    }

    final hasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => KonfirmasiSetorScreen(token: tokenBersih),
      ),
    );

    if (hasil == true) _muatUlang();
  }

  Future<void> _bukaPemindai() async {
    final hasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ScanSetorScreen()),
    );

    if (hasil == true) _muatUlang();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LivoraTheme.latar,
      body: _memuat
          ? const Memuat()
          : _galat != null
          ? TampilanGalat(pesan: _galat!, onCobaLagi: _muatUlang)
          : RefreshIndicator(
              onRefresh: _muatUlang,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(0, 0, 0, 24),
                children: [
                  _hero(),
                  const SizedBox(height: 18),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Riwayat Setor',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: LivoraTheme.teks,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_transaksi.isEmpty)
                    const TampilanKosong(
                      ikon: Icons.receipt_long_outlined,
                      pesan:
                          'Belum ada transaksi setor. Pindai QR di titik Livora untuk memulai.',
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: _transaksi.map(_kartuTransaksi).toList(),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  /// Header terang bersih satu bahasa dengan beranda: judul, kartu alur
  /// 3 langkah + CTA pindai QR hijau segar + opsi kode manual.
  Widget _hero() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: LivoraTheme.hijauMuda,
                  borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
                ),
                child: Icon(
                  Icons.recycling,
                  color: LivoraTheme.hijau,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Setor Sampah',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: LivoraTheme.teks,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Petugas menimbang sampahmu lalu membuat QR.\nPindai, konfirmasi, dan koin masuk ke saldo koin.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: LivoraTheme.teksSekunder,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: LivoraTheme.permukaan,
              borderRadius: BorderRadius.circular(LivoraTheme.radiusXl),
              border: Border.all(color: LivoraTheme.garis),
              boxShadow: LivoraTheme.bayanganKartu(),
            ),
            child: Column(
              children: [
                // Langkah alur: Timbang -> Pindai QR -> Koin cair.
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
                      // Expanded + FittedBox: label mengecil bila layar sempit,
                      // tidak meluber keluar kartu.
                      Expanded(
                        child: FittedBox(
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.scaleDown,
                          child: _langkahChip(1, 'Timbang'),
                        ),
                      ),
                      Icon(
                        Icons.keyboard_double_arrow_right,
                        color: LivoraTheme.hijau,
                        size: 16,
                      ),
                      Expanded(
                        child: FittedBox(
                          alignment: Alignment.center,
                          fit: BoxFit.scaleDown,
                          child: _langkahChip(2, 'Pindai QR'),
                        ),
                      ),
                      Icon(
                        Icons.keyboard_double_arrow_right,
                        color: LivoraTheme.hijau,
                        size: 16,
                      ),
                      Expanded(
                        child: FittedBox(
                          alignment: Alignment.centerRight,
                          fit: BoxFit.scaleDown,
                          child: _langkahChip(3, 'Koin cair'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _bukaPemindai,
                    style: FilledButton.styleFrom(
                      backgroundColor: LivoraTheme.hijauTombol,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    icon: const Icon(Icons.qr_code_scanner, size: 20),
                    label: const Text(
                      'Pindai QR di Lokasi Livora',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                // Kamera bermasalah? Kode manual tetap tersedia (pilihan sekunder).
                TextButton(
                  onPressed: _inputTokenManual,
                  style: TextButton.styleFrom(
                    foregroundColor: LivoraTheme.hijauTua,
                  ),
                  child: const Text(
                    'Kamera tidak bisa dipakai? Masukkan kode manual',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Langkah alur: lingkaran nomor + label di atas latar hijau muda.
  Widget _langkahChip(int nomor, String label) {
    return Row(
      children: [
        Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: LivoraTheme.hijau,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$nomor',
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              height: 1,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: LivoraTheme.hijauTua,
          ),
        ),
      ],
    );
  }

  /// Buka struk setoran. Dipakai oleh tap kartu dan tombol "Lihat Struk".
  Future<void> _bukaStruk(int? id) async {
    if (id == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => StrukSetorScreen(transaksiId: id)),
    );
  }

  Widget _kartuTransaksi(dynamic item) {
    final t = item as Map<String, dynamic>;
    final details = (t['details'] ?? const []) as List<dynamic>;
    final status = (t['status'] ?? '-') as String;
    final totalKoin = numDari(t['total_koin']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
        boxShadow: LivoraTheme.bayanganKartu(),
      ),
      child: Material(
        color: LivoraTheme.permukaan,
        borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
        child: InkWell(
          borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
          onTap: () => _bukaStruk((t['id'] as num?)?.toInt()),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        formatTanggalWaktu(t['created_at'] as String?),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: LivoraTheme.teks,
                        ),
                      ),
                    ),
                    ChipStatus(
                      label: labelStatusSetor(status),
                      warna: warnaStatus(status),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (details.isEmpty)
                  Text(
                    'Tidak ada rincian jenis sampah.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: LivoraTheme.teksSekunder,
                    ),
                  )
                else
                  ...details.map((d) {
                    final detail = d as Map<String, dynamic>;
                    final jenis =
                        (detail['jenis_sampah'] ?? const {})
                            as Map<String, dynamic>;
                    final berat = numDari(detail['jumlah'] ?? detail['berat']);
                    final subtotal = numDari(
                      detail['koin_subtotal'] ?? detail['subtotal_koin'],
                    );
                    final satuan = (jenis['satuan'] ?? 'kg') as String;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              (jenis['nama_jenis'] ?? 'Sampah') as String,
                              style: TextStyle(
                                fontSize: 13,
                                color: LivoraTheme.teks,
                              ),
                            ),
                          ),
                          Text(
                            '${formatBerat(berat).replaceAll(' kg', '')} $satuan',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: LivoraTheme.teksSekunder,
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 86,
                            child: Text(
                              '+${formatKoin(subtotal)}',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: LivoraTheme.hijauTua,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Koin',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: LivoraTheme.teks,
                      ),
                    ),
                    Text(
                      '+${formatKoin(totalKoin)} koin',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: LivoraTheme.hijauTua,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Aksi eksplisit: pengguna tidak perlu menebak bahwa kartu
                // bisa diketuk. Tombol ini membuka struk yang sama.
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: LivoraTheme.hijauMuda,
                    borderRadius: BorderRadius.circular(
                      LivoraTheme.radiusKecil,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 15,
                        color: LivoraTheme.hijau,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Bukti setoran tersimpan',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: LivoraTheme.teksSekunder,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.visibility_outlined,
                        size: 16,
                        color: LivoraTheme.hijauTua,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Lihat Struk',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: LivoraTheme.hijauTua,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
