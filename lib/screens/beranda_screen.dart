import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/sesi.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import 'kuis_screen.dart';
import 'misi_screen.dart';
import 'notifikasi_screen.dart';

/// Beranda, dashboard ringkas: hero saldo, pintasan 1 baris, kartu misi
/// hari ini, lalu dampak. Prinsip: CTA utama (Setor) paling menonjol.
/// Klaim hadiah harian sekarang lewat halaman Misi, jadi beranda tidak lagi
/// memasang popup kalender 7 hari.
class BerandaScreen extends StatefulWidget {
  const BerandaScreen({super.key, required this.pindahTab});

  /// Dipakai agar aksi cepat bisa memindahkan tab di HomeShell.
  final void Function(int) pindahTab;

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  Map<String, dynamic>? _user;
  Map<String, dynamic>? _wallet;
  Map<String, dynamic>? _misiBeranda;
  bool _memuat = true;
  String? _galat;
  int _jumlahNotifikasiBaru = 0;

  @override
  void initState() {
    super.initState();
    _muatUlang();
  }

  String get _sapaan {
    final jam = DateTime.now().hour;
    if (jam < 11) return 'Selamat pagi';
    if (jam < 15) return 'Selamat siang';
    if (jam < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  Future<void> _muatUlang() async {
    setState(() {
      _memuat = _user == null;
      _galat = null;
    });

    try {
      final hasil = await Future.wait([
        ApiClient.get('/auth/me'),
        ApiClient.get('/wallet'),
        ApiClient.get('/transaksi-koin'),
        ApiClient.get('/permintaan-reward'),
        bacaNotifikasiTerlihat(),
        // Gagal fetch misi tidak boleh menggagalkan seluruh beranda, jadi
        // error-nya ditangkap sendiri di sini.
        ApiClient.get('/missions').catchError((_) => const {}),
      ]);
      if (!mounted) return;
      setState(() {
        _user = (hasil[0]['data']?['user'] ?? const {}) as Map<String, dynamic>;
        _wallet = (hasil[1]['data'] ?? const {}) as Map<String, dynamic>;
        _jumlahNotifikasiBaru = _hitungBaru(hasil[2], hasil[3], hasil[4]);
        _misiBeranda = _misiUtama(hasil[5]);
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

  /// Hitung aktivitas (koin + reward) yang lebih baru dari pembukaan
  /// notifikasi terakhir. Gagal hitung = 0, jangan ganggu beranda.
  int _hitungBaru(dynamic koinResp, dynamic rewardResp, dynamic terlihat) {
    if (terlihat is! DateTime) return 0;
    final DateTime terakhir = terlihat;
    int hitung = 0;

    for (final respons in [koinResp, rewardResp]) {
      final blok = respons?['data'];
      List<dynamic> daftar = const [];
      if (blok is Map<String, dynamic>) {
        daftar = (blok['data'] ?? const []) as List<dynamic>;
      } else if (blok is List) {
        daftar = blok;
      }
      for (final item in daftar) {
        if (item is! Map<String, dynamic>) continue;
        final t = DateTime.tryParse('${item['created_at']}')?.toLocal();
        if (t != null && t.isAfter(terakhir)) hitung++;
      }
    }
    return hitung;
  }

  /// Buka halaman notifikasi; kembali = tandai terlihat & segarkan badge.
  Future<void> _bukaNotifikasi() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotifikasiScreen()),
    );
    if (!mounted) return;
    final terlihat = await bacaNotifikasiTerlihat();
    if (!mounted || terlihat == null) return;
    setState(() => _jumlahNotifikasiBaru = 0);
  }

  /// Misi utama utk kartu beranda: misi daily pertama yang belum klaim,
  /// kalau tidak ada ambil misi daily pertama saja. Null = tidak tampil.
  Map<String, dynamic>? _misiUtama(dynamic respons) {
    final blok = respons?['data'];
    List<dynamic> daftar = const [];
    if (blok is Map<String, dynamic>) {
      daftar = (blok['data'] ?? const []) as List<dynamic>;
    } else if (blok is List) {
      daftar = blok;
    }

    Map<String, dynamic>? pertama;
    for (final item in daftar) {
      if (item is! Map<String, dynamic>) continue;
      final tipe = '${item['tipe'] ?? ''}';
      final status = '${item['status'] ?? ''}';
      if (tipe != 'daily') continue;
      pertama ??= item;
      if (status != 'claimed' && status != 'completed') return item;
    }
    return pertama;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _memuat
          ? const Memuat()
          : _galat != null
          ? TampilanGalat(pesan: _galat!, onCobaLagi: _muatUlang)
          : RefreshIndicator(
              onRefresh: _muatUlang,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(0, 0, 0, 96),
                children: [
                  _header(),
                  const SizedBox(height: 14),
                  _pintasan(),
                  const SizedBox(height: 16),
                  if (_misiBeranda != null) ...[
                    _kartuMisi(),
                    const SizedBox(height: 16),
                  ],
                  _statDampak(),
                  const SizedBox(height: 16),
                ],
              ),
            ),
    );
  }

  /// Header terang bersih: brand + sapaan + bel di atas latar terang,
  /// lalu 1 kartu saldo hijau segar + tombol setor utama.
  Widget _header() {
    final nama = ((_user?['name'] ?? 'Member') as String).split(' ').first;
    final saldo = numDari(_wallet?['saldo_koin']);
    final tersedia = numDari(_wallet?['saldo_tersedia']);
    final totalDiperoleh = numDari(_wallet?['total_koin_diperoleh']);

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
              // Expanded + ellipsis supaya nama panjang tidak keluar kotak.
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _sapaan.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                        color: LivoraTheme.teksSekunder,
                      ),
                    ),
                    Text(
                      nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: LivoraTheme.teks,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // Bel notifikasi (feedback user: gantikan tombol reload).
              // Muat ulang tetap ada lewat tarik-ke-bawah (RefreshIndicator).
              // Ada notif baru -> bel kinek-kinek kecil (micro-interaction).
              if (_jumlahNotifikasiBaru > 0)
                _BelWiggle(
                  onTap: _bukaNotifikasi,
                  jumlah: _jumlahNotifikasiBaru,
                )
              else
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: LivoraTheme.permukaan,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: LivoraTheme.garis),
                      ),
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        onPressed: _bukaNotifikasi,
                        tooltip: 'Notifikasi',
                        icon: Icon(
                          Icons.notifications_none_outlined,
                          color: LivoraTheme.teks,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 18),

          // Kartu saldo tunggal hijau segar (tidak gelap, tidak bertumpuk).
          Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 16, 16),
            decoration: BoxDecoration(
              // Warna solid, bukan gradien: aman di tema terang dan gelap.
              color: LivoraTheme.hijauHero,
              borderRadius: BorderRadius.circular(LivoraTheme.radiusXl),
              boxShadow: LivoraTheme.bayanganKartu(LivoraTheme.hijau),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SALDO KOIN',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: LivoraTheme.teksKartuHijau,
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Micro-interaction: angka saldo count-up (700 ms).
                          TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0, end: saldo),
                            duration: const Duration(milliseconds: 700),
                            curve: Curves.easeOutCubic,
                            builder: (context, nilai, _) => Text(
                              formatKoin(nilai),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.8,
                              ),
                            ),
                          ),
                          Text(
                            'Koin ditahan: ${formatKoin(saldo - tersedia)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: LivoraTheme.teksKartuHijau,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Kotak koin kuning: total koin yang pernah member kumpulkan.
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 112),
                      child: Column(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: LivoraTheme.koin,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.monetization_on_outlined,
                              color: Colors.white,
                              size: 23,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Total ${formatKoin(totalDiperoleh)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: LivoraTheme.teksKartuHijau,
                            ),
                          ),
                          Text(
                            'koin didapat',
                            style: TextStyle(
                              fontSize: 9,
                              color: LivoraTheme.teksKartuHijau,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: LivoraTheme.diAtasPutih,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    onPressed: () => widget.pindahTab(1),
                    icon: const Icon(Icons.camera_alt_outlined, size: 20),
                    label: const Text(
                      'Setor Sampah Sekarang',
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

  Widget _statDampak() {
    final totalKoin = numDari(_wallet?['total_koin_diperoleh']);
    final totalKg = numDari(_wallet?['total_sampah_kg']);
    final totalLiter = numDari(_wallet?['total_sampah_liter']);
    final member = (_wallet?['status_member'] ?? 'Bronze') as String;

    // Empat kotak terpisah supaya angka kg dan liter tidak tercampur dalam
    // satu baris yang membuat keduanya susah dibaca.
    final kotak = <Widget>[
      _itemStat(Icons.workspace_premium_outlined, member, 'Level member'),
      _itemStat(
        Icons.scale_outlined,
        formatBerat(totalKg).replaceAll(' kg', ''),
        'Sampah (kg)',
      ),
      _itemStat(
        Icons.water_drop_outlined,
        numDari(totalLiter).toStringAsFixed(0),
        'Sampah (liter)',
      ),
      _itemStat(
        Icons.monetization_on_outlined,
        formatKoin(totalKoin),
        'Total koin didapat',
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dampak Kamu',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: LivoraTheme.teks,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
            decoration: BoxDecoration(
              color: LivoraTheme.permukaan,
              borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
              boxShadow: LivoraTheme.bayanganKartu(),
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: kotak[0]),
                    Expanded(child: kotak[1]),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Divider(height: 1, color: LivoraTheme.garis),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: kotak[2]),
                    Expanded(child: kotak[3]),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemStat(IconData ikon, String nilai, String label) {
    return Column(
      children: [
        Icon(ikon, size: 22, color: LivoraTheme.hijau),
        const SizedBox(height: 6),
        Text(
          nilai,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: LivoraTheme.teks,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: LivoraTheme.teksSekunder),
        ),
      ],
    );
  }

  /// Pintasan: 1 baris, 4 tujuan TEAL saja, Setor | Misi | Kuis | Wallet.
  /// Tap area besar (wall-width) supaya ramah ibu jari.
  Widget _pintasan() {
    Widget item(
      IconData ikon,
      String label,
      VoidCallback onTap, {
      bool utama = false,
    }) {
      return Expanded(
        child: Material(
          color: utama ? LivoraTheme.hijau : LivoraTheme.permukaan,
          borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: utama
                          ? Colors.white.withValues(alpha: 0.16)
                          : LivoraTheme.hijauMuda,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      ikon,
                      size: 22,
                      color: utama ? Colors.white : LivoraTheme.hijau,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: utama ? Colors.white : LivoraTheme.teks,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          item(
            Icons.camera_alt_outlined,
            'Setor',
            () => widget.pindahTab(1),
            utama: true,
          ),
          const SizedBox(width: 10),
          item(Icons.flag_outlined, 'Misi', () => _buka(const MisiScreen())),
          const SizedBox(width: 10),
          item(Icons.quiz_outlined, 'Kuis', () => _buka(const KuisScreen())),
        ],
      ),
    );
  }

  /// Kartu misi hari ini: satu kartu ringkas, bukan daftar penuh.
  Widget _kartuMisi() {
    final misi = _misiBeranda!;
    final judul = '${misi['judul'] ?? 'Misi Hari Ini'}';
    final hadiah = formatKoin(numDari(misi['koin_reward']));
    final target = numDari(misi['target_jumlah']);
    final progres = numDari(misi['progress']).clamp(0, target);
    final selesai =
        '${misi['status']}' == 'claimed' || '${misi['status']}' == 'completed';
    final persen = target > 0 ? (progres / target) : 0.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: LivoraTheme.permukaan,
        borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
        child: InkWell(
          onTap: () => _buka(const MisiScreen()),
          borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
              boxShadow: LivoraTheme.bayanganKartu(),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: selesai
                        ? LivoraTheme.koinLatar
                        : LivoraTheme.hijauMuda,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    selesai ? Icons.emoji_events_outlined : Icons.flag_outlined,
                    color: selesai ? LivoraTheme.koinTeks : LivoraTheme.hijau,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Misi hari ini: $judul',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: LivoraTheme.teks,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: selesai ? 1 : persen,
                          minHeight: 6,
                          backgroundColor: LivoraTheme.garis,
                          color: selesai ? LivoraTheme.koin : LivoraTheme.hijau,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        selesai
                            ? 'Selesai, hadiah $hadiah sudah diambil'
                            : 'Hadiah +$hadiah koin',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: selesai
                              ? LivoraTheme.koinTeks
                              : LivoraTheme.teksSekunder,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right, color: LivoraTheme.teksPucat),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _buka(Widget layar) {
    Navigator.push(context, halamanFade(layar)).then((_) {
      // Klaim misi/kuis di layar tujuan mengubah saldo; beranda harus ikut
      // segar saat kembali supaya angka koin tidak tertinggal.
      if (mounted) _muatUlang();
    });
  }
}

/// Bel kekine-kinek halus, dipakai saat ada notifikasi baru supaya mata
/// tertarik tanpa ganggu; balunya ikut bisa dipencet.
class _BelWiggle extends StatefulWidget {
  const _BelWiggle({required this.onTap, required this.jumlah});

  final VoidCallback onTap;
  final int jumlah;

  @override
  State<_BelWiggle> createState() => _BelWiggleState();
}

class _BelWiggleState extends State<_BelWiggle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _kontrol = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _kontrol.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedBuilder(
          animation: _kontrol,
          builder: (context, anak) {
            // -1..1 -> goyang -0.16..0.16 radian.
            final nilai = _kontrol.value * 2 - 1;

            return Transform.rotate(angle: 0.16 * nilai, child: anak);
          },
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: LivoraTheme.permukaan,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: LivoraTheme.garis),
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: widget.onTap,
              tooltip: 'Notifikasi',
              icon: Icon(
                Icons.notifications_none_outlined,
                color: LivoraTheme.teks,
              ),
            ),
          ),
        ),
        Positioned(
          top: -4,
          right: -4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            constraints: const BoxConstraints(minWidth: 17),
            height: 17,
            decoration: BoxDecoration(
              color: LivoraTheme.hijau,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: LivoraTheme.latar, width: 2),
            ),
            child: Center(
              child: Text(
                widget.jumlah > 9 ? '9+' : '${widget.jumlah}',
                style: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  height: 1,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
