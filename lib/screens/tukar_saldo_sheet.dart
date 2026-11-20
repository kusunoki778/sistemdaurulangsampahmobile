import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import '../widgets/ui_sukses.dart';
import 'payout_sandbox_screen.dart';

/// Bottom sheet "Kirim Koin ke E-wallet".
///
/// Koin ditukar menjadi rupiah lalu dikirim ke e-wallet pilihan member
/// (DANA, OVO, ShopeePay, LinkAja, AstraPay). Form tujuan diisi SEKALI di
/// sini; layar berikutnya hanya menampilkan ringkasan dan status pengiriman.
class TukarSaldoSheet extends StatefulWidget {
  final double saldoTersedia;

  const TukarSaldoSheet({super.key, required this.saldoTersedia});

  /// Tampilkan sheet; hasil `true` = pencairan berhasil (caller harus refresh).
  static Future<bool> tampilkan(
    BuildContext context,
    double saldoTersedia,
  ) async {
    final hasil = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TukarSaldoSheet(saldoTersedia: saldoTersedia),
    );
    return hasil == true;
  }

  @override
  State<TukarSaldoSheet> createState() => _TukarSaldoSheetState();
}

class _TukarSaldoSheetState extends State<TukarSaldoSheet> {
  static const _nominalCepat = <int>[100, 500, 1000];

  static const _metode = <String, String>{
    'dana': 'DANA',
    'ovo': 'OVO',
    'shopeepay': 'ShopeePay',
    'linkaja': 'LinkAja',
    'astrapay': 'AstraPay',
  };

  /// Minimal pencairan untuk semua e-wallet: 100 koin = Rp 10.000.
  static const int _minKoin = 100;

  final _kontrolJumlah = TextEditingController();
  final _kontrolNomor = TextEditingController();
  final _kontrolNama = TextEditingController();
  final _bentuk = GlobalKey<FormState>();

  int _terpilih = 100;
  double _kustom = 0;
  String _metodeTerpilih = 'dana';
  bool _mengirim = false;

  double get _jumlah => _terpilih >= 0 ? _terpilih.toDouble() : _kustom;

  String get _labelMetode => _metode[_metodeTerpilih] ?? _metodeTerpilih;

  @override
  void initState() {
    super.initState();
    // Chip default tidak boleh melebihi saldo.
    if (_terpilih > widget.saldoTersedia) {
      _terpilih = widget.saldoTersedia.floor() >= _minKoin ? _minKoin : 0;
    }
  }

  @override
  void dispose() {
    _kontrolJumlah.dispose();
    _kontrolNomor.dispose();
    _kontrolNama.dispose();
    super.dispose();
  }

  void _pilihChip(int nilai) {
    setState(() {
      _terpilih = nilai;
      _kustom = 0;
      _kontrolJumlah.clear();
    });
  }

  void _setKustom(String teks) {
    final nilai =
        double.tryParse(teks.replaceAll('.', '').replaceAll(',', '.')) ?? 0;
    setState(() {
      _kustom = nilai;
      _terpilih = -1;
    });
  }

  Future<void> _ajukan() async {
    if (_jumlah < _minKoin) {
      hapticGagal();
      tampilkanSnackbar(
        context,
        'Minimal pencairan 100 koin (Rp 10.000).',
        galat: true,
      );
      return;
    }
    if (_jumlah > widget.saldoTersedia + 0.0001) {
      hapticGagal();
      tampilkanSnackbar(
        context,
        'Koin tidak cukup. Tersedia ${formatKoin(widget.saldoTersedia)} koin.',
        galat: true,
      );
      return;
    }
    if (!(_bentuk.currentState?.validate() ?? false)) return;

    setState(() => _mengirim = true);
    try {
      final nama = _kontrolNama.text.trim();
      final nomor = _kontrolNomor.text.trim();
      final respons = await ApiClient.post(
        '/permintaan-reward/konversi-saldo',
        body: {
          'jumlah_koin': _jumlah,
          'metode': _metodeTerpilih,
          'nomor_tujuan': nomor,
          'nama_pemilik': nama,
        },
      );
      final data = (respons['data'] ?? {}) as Map<String, dynamic>;

      if (!mounted) return;

      // Form tujuan tidak diulang di layar berikutnya; data yang sudah
      // diisi diteruskan supaya member hanya mengonfirmasi.
      final hasilPayout = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => PayoutSandboxScreen(
            data: {
              ...data,
              'nama_pemilik': nama,
              'nomor_tujuan': '${data['nomor_tujuan'] ?? nomor}',
            },
          ),
        ),
      );

      if (!mounted) return;

      if (hasilPayout == true) {
        hapticSukses();
        tampilkanSuksesKonfeti(
          context,
          judul: 'Pencairan Berhasil',
          penjelas: '${formatRupiah(_jumlah * 100)} dikirim ke $_labelMetode.',
        );
      }
      Navigator.pop(context, hasilPayout);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _mengirim = false);
      hapticGagal();
      tampilkanSnackbar(context, e.errorPertama, galat: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bawah = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bawah),
      child: Container(
        decoration: BoxDecoration(
          color: LivoraTheme.permukaan,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(LivoraTheme.radiusXl),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SingleChildScrollView(
          child: Form(
            key: _bentuk,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: LivoraTheme.garis,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Kirim Koin ke E-wallet',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: LivoraTheme.teks,
                  ),
                ),
                Text(
                  'Kurs: 1 koin = Rp 100. Tersedia '
                  '${formatKoin(widget.saldoTersedia)} koin.',
                  style: TextStyle(
                    fontSize: 12,
                    color: LivoraTheme.teksSekunder,
                  ),
                ),
                const SizedBox(height: 14),

                // Penjelasan singkat: satu tujuan, alurnya jelas.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 16,
                      color: LivoraTheme.hijauTua,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Dana dikirim ke e-wallet pilihanmu. Minimal 100 koin '
                        '(Rp 10.000). Koin ditahan dulu sampai dana masuk.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: LivoraTheme.teksSekunder,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Text(
                  'Pilih jumlah koin',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: LivoraTheme.teks,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final nominal in _nominalCepat)
                      _chipNominal(nominal, nominal == _terpilih),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _kontrolJumlah,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Jumlah lain',
                    suffixText: 'koin',
                    helperText: 'Minimal 100 koin',
                  ),
                  onChanged: _setKustom,
                ),
                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: LivoraTheme.hijauMuda,
                    borderRadius: BorderRadius.circular(
                      LivoraTheme.radiusSedang,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Kamu terima',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: LivoraTheme.teksSekunder,
                        ),
                      ),
                      Text(
                        formatRupiah(_jumlah > 0 ? _jumlah * 100 : 0),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: LivoraTheme.hijauTua,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                DropdownButtonFormField<String>(
                  initialValue: _metodeTerpilih,
                  decoration: const InputDecoration(
                    labelText: 'E-wallet tujuan',
                    helperText: 'Pilih sesuai akun yang kamu miliki',
                  ),
                  items: [
                    for (final entry in _metode.entries)
                      DropdownMenuItem(value: entry.key, child: Text(entry.value)),
                  ],
                  onChanged: (v) => setState(() => _metodeTerpilih = v ?? 'dana'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _kontrolNomor,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Nomor $_labelMetode',
                    hintText: '08xxxxxxxxxx',
                    helperText: 'Nomor yang terdaftar di akun $_labelMetode',
                  ),
                  validator: (teks) {
                    final nilai = (teks ?? '').replaceAll(RegExp(r'\D'), '');
                    if (!nilai.startsWith('08') ||
                        nilai.length < 10 ||
                        nilai.length > 14) {
                      return 'Nomor e-wallet harus diawali 08 dan 10-14 digit.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _kontrolNama,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Nama pemilik akun',
                    hintText: 'Sesuai akun $_labelMetode',
                    helperText:
                        'Nama yang tidak cocok bisa membuat pengiriman gagal',
                  ),
                  validator: (teks) {
                    if ((teks?.trim().length ?? 0) < 3) {
                      return 'Nama minimal 3 huruf.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _mengirim ? null : _ajukan,
                  icon: _mengirim
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_outlined, size: 20),
                  label: Text(
                    _mengirim ? 'Memproses...' : 'Lanjut Kirim ke E-wallet',
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Koin ditahan dulu. Baru dipotong setelah dana benar-benar '
                  'masuk ke e-walletmu. Kalau gagal, koin kembali utuh.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: LivoraTheme.teksPucat),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chipNominal(int nilai, bool aktif) {
    return ChoiceChip(
      label: Text('$nilai koin'),
      selected: aktif,
      selectedColor: LivoraTheme.hijauTombol,
      labelStyle: TextStyle(
        color: aktif ? Colors.white : LivoraTheme.teks,
        fontWeight: FontWeight.w700,
      ),
      backgroundColor: LivoraTheme.latar,
      showCheckmark: false,
      onSelected: (_) => _pilihChip(nilai),
    );
  }
}
