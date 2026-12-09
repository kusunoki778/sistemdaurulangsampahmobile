import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import 'kupon_reward_screen.dart';
import 'reward_detail_screen.dart';
import 'scan_konfirmasi_reward_screen.dart';
import 'tukar_saldo_sheet.dart';

/// Tab Reward - aksi ambil (scan/kode), katalog reward + riwayat kupon.
class RewardScreen extends StatefulWidget {
  const RewardScreen({super.key});

  @override
  State<RewardScreen> createState() => _RewardScreenState();
}

class _RewardScreenState extends State<RewardScreen> {
  int _tab = 0; // 0: katalog, 1: riwayat
  List<dynamic> _katalog = [];
  List<dynamic> _riwayat = [];
  double _saldoTersedia = 0;
  bool _memuat = true;
  bool _muatRiwayat = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muatKatalog();
  }

  /// Buka sheet tukar koin ke saldo Dana (hadiah bentuk harga/saldo).
  Future<void> _bukaTukarSaldo() async {
    final sukses = await TukarSaldoSheet.tampilkan(context, _saldoTersedia);
    if (sukses) _loadRiwayat();
  }

  Future<void> _muatKatalog() async {
    setState(() => _memuat = true);
    try {
      final respons = await ApiClient.get('/rewards');
      final wallet = await ApiClient.get('/wallet');
      if (!mounted) return;
      setState(() {
        // Hadiah tipe saldo_digital tidak ditampilkan sebagai katalog,
        // tukar saldo punya form sendiri (kanal "Tukar Koin ke Saldo").
        _katalog = (respons['data'] ?? [])
            .where((r) => r['tipe'] != 'saldo_digital')
            .toList();
        _saldoTersedia = numDari(wallet['data']?['saldo_tersedia'] ?? 0);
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

  Future<void> _loadRiwayat() async {
    setState(() => _muatRiwayat = true);
    try {
      final respons = await ApiClient.get('/permintaan-reward');
      if (!mounted) return;
      setState(() {
        _riwayat = respons['data']?['data'] ?? [];
        _muatRiwayat = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      tampilkanSnackbar(context, e.message, galat: true);
      setState(() => _muatRiwayat = false);
    }
  }

  Future<void> _lihatDetail(int rewardId) async {
    final hasil = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(builder: (_) => RewardDetailScreen(rewardId: rewardId)),
    );

    if (hasil != null) {
      _loadRiwayat();
    }
  }

  /// Buka pemindai QR Pengambilan Hadiah. Petugas menampilkan QR dari CMS,
  /// lalu member memindai (payload QR: "LIVORA-REWARD:token").
  Future<void> _bukaScan() async {
    final selesai = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ScanKonfirmasiRewardScreen()),
    );

    if (selesai == true) _loadRiwayat();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LivoraTheme.latar,
      body: _memuat
          ? const Memuat()
          : _galat != null
          ? TampilanGalat(pesan: _galat!, onCobaLagi: _muatKatalog)
          : Column(
              children: [
                _hero(),
                _tabBar(),
                Expanded(child: _tab == 0 ? _tabKatalog() : _tabRiwayat()),
              ],
            ),
    );
  }

  /// Header terang bersih satu bahasa dengan beranda: judul + 1 kartu koin
  /// hijau segar beserta CTA scan pengambilan.
  Widget _hero() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 4),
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
                  Icons.card_giftcard_rounded,
                  color: LivoraTheme.hijau,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Reward',
                style: TextStyle(
                  color: LivoraTheme.teks,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Kartu koin tersedia + aksi pindai QR pengambilan hadiah.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  LivoraTheme.hijauHero,
                  LivoraTheme.hijau,
                ],
              ),
              borderRadius: BorderRadius.circular(LivoraTheme.radiusXl),
              boxShadow: LivoraTheme.bayanganKartu(LivoraTheme.hijau),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.stars_outlined,
                        color: LivoraTheme.koin,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Koin tersedia',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: LivoraTheme.teksKartuHijau,
                          ),
                        ),
                        Text(
                          formatKoin(_saldoTersedia),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // Aksi ambil reward: user memindai QR yang ditampilkan admin.
                // Feedback user: TIDAK ada lagi input kode kupon manual.
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _bukaScan,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: LivoraTheme.diAtasPutih,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.qr_code_scanner, size: 20),
                    label: const Text(
                      'Pindai QR Pengambilan dari Petugas',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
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

  /// Tab segment: pill rounded flat (Katalog / Riwayat).
  Widget _tabBar() {
    Widget tab(String label, int indeks) {
      final aktif = _tab == indeks;
      return Expanded(
        child: GestureDetector(
          onTap: () {
            setState(() => _tab = indeks);
            if (indeks == 1) _loadRiwayat();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: aktif ? LivoraTheme.permukaan : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: aktif ? LivoraTheme.hijau : LivoraTheme.teksSekunder,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: LivoraTheme.latar,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: LivoraTheme.garis),
      ),
      child: Row(children: [tab('Katalog', 0), tab('Riwayat', 1)]),
    );
  }

  Widget _tabKatalog() {
    if (_memuat) return const BarisSkeleton(jumlahBaris: 3);
    if (_galat != null) {
      return TampilanGalat(pesan: _galat!, onCobaLagi: _muatKatalog);
    }
    if (_katalog.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _bannerTukarSaldo(),
          const SizedBox(height: 12),
          Text(
            'Belum ada hadiah di katalog. Cek lagi nanti ya!',
            textAlign: TextAlign.center,
            style: TextStyle(color: LivoraTheme.teksPucat),
          ),
        ],
      );
    }

    final katalogTerlihat = _katalog;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: katalogTerlihat.length + 2,
      itemBuilder: (_, i) {
        // Banner CTA tukar saldo di atas katalog.
        if (i == 0) return _bannerTukarSaldo();
        if (i == 1) return _judulKatalog();
        final reward = katalogTerlihat[i - 2] as Map<String, dynamic>;
        return _kartuKatalog(reward);
      },
    );
  }

  /// Judul kecil + jumlah item, supaya katalog tidak terasa seperti
  /// tumpukan kartu tanpa konteks.
  Widget _judulKatalog() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 18, 2, 10),
      child: Row(
        children: [
          Text(
            'Hadiah Pilihan',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: LivoraTheme.teks,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: LivoraTheme.hijauMuda,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${_katalog.length} hadiah',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: LivoraTheme.hijauTua,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Kartu katalog: gambar, jenis hadiah, harga koin, dan status stok
  /// dalam satu pandangan.
  Widget _kartuKatalog(Map<String, dynamic> reward) {
    final stok = numDari(reward['stok']).toInt();
    final habis = stok <= 0;
    final nama = (reward['nama_reward'] ?? 'Reward') as String;
    final fisik = (reward['tipe'] ?? 'barang') == 'barang';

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
          onTap: () => _lihatDetail(reward['id'] as int),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(
                        LivoraTheme.radiusSedang,
                      ),
                      child: Container(
                        width: 92,
                        height: 92,
                        color: LivoraTheme.hijauMuda,
                        child: reward['gambar'] != null
                            ? Image.network(
                                reward['gambar'] as String,
                                fit: BoxFit.cover,
                                errorBuilder: (ctx, err, trace) => Icon(
                                  Icons.card_giftcard,
                                  color: LivoraTheme.hijau,
                                  size: 34,
                                ),
                              )
                            : Icon(
                                Icons.card_giftcard,
                                color: LivoraTheme.hijau,
                                size: 34,
                              ),
                      ),
                    ),
                    Positioned(
                      left: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: fisik
                              ? Colors.white
                              : LivoraTheme.koinLatar,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: Text(
                          fisik ? 'Fisik' : 'Digital',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: fisik
                                ? LivoraTheme.hijauTua
                                : LivoraTheme.koinTeks,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nama,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: LivoraTheme.teks,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: LivoraTheme.koinLatar,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.stars_rounded,
                              size: 13,
                              color: LivoraTheme.koinTeks,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${formatKoin(reward['koin_dibutuhkan'] ?? 0)} koin',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: LivoraTheme.koinTeks,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: habis
                                  ? LivoraTheme.bahaya
                                  : LivoraTheme.hijau,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            habis
                                ? 'Stok habis'
                                : stok >= 999
                                ? 'Stok tersedia'
                                : 'Stok $stok',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: habis
                                  ? LivoraTheme.bahaya
                                  : LivoraTheme.teksSekunder,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: LivoraTheme.teksPucat,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Buka struk kupon dari riwayat. Dipakai tap kartu dan tombol
  /// "Lihat Struk".
  Future<void> _bukaKupon(int? id) async {
    if (id == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => KuponRewardScreen(permintaanId: id)),
    );
  }

  Widget _tabRiwayat() {
    if (_muatRiwayat) return const BarisSkeleton(jumlahBaris: 3);
    if (_riwayat.isEmpty) {
      return const TampilanKosong(
        ikon: Icons.receipt_long_outlined,
        pesan: 'Belum ada riwayat penukaran reward.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: _riwayat.length,
      itemBuilder: (_, i) {
        final item = _riwayat[i] as Map<String, dynamic>;
        final status = item['status'] ?? '';
        final statusLabel = labelStatusReward(status);
        final statusColor = _statusWarna(status);

        return GestureDetector(
          onTap: () => _bukaKupon(item['id'] as int?),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
              boxShadow: LivoraTheme.bayanganKartu(),
            ),
            child: Material(
              color: LivoraTheme.permukaan,
              borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item['reward']?['nama_reward'] ?? 'Reward',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: LivoraTheme.teks,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            statusLabel,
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Tukar: ${formatKoin(item['koin_ditukar'] ?? 0)} koin',
                          style: TextStyle(
                            fontSize: 12,
                            color: LivoraTheme.teksSekunder,
                          ),
                        ),
                        Text(
                          formatTanggal(item['created_at']),
                          style: TextStyle(
                            fontSize: 12,
                            color: LivoraTheme.teksPucat,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Aksi eksplisit ke struk kupon, bukan hanya tap kartu.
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
                              'Struk penukaran reward',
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
      },
    );
  }

  /// Banner "Tukar Koin ke Saldo", pintu hadiah bentuk saldo (Dana, dst).
  Widget _bannerTukarSaldo() {
    return GestureDetector(
      onTap: _bukaTukarSaldo,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: LivoraTheme.hijauHero,
          borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(LivoraTheme.radiusKecil),
              ),
              child: const Icon(
                Icons.payments_outlined,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tukar Koin',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Kurs 1 koin = Rp 100. Kirim ke DANA, OVO, dan ShopeePay',
                    style: TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Color _statusWarna(String status) {
    return switch (status) {
      'siap_diambil' => LivoraTheme.hijau,
      'selesai' => LivoraTheme.hijau,
      'diproses' => Colors.orange,
      'ditolak' || 'gagal' || 'dibatalkan' => LivoraTheme.bahaya,
      'kedaluwarsa' => LivoraTheme.teksSekunder,
      _ => LivoraTheme.teksPucat,
    };
  }
}
