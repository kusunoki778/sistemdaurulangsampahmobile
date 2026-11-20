import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';

/// Umpan balik sukses ala aplikasi teratas: haptic + overlay konfeti.
/// Pemakaian: setelah aksi penting sukses (klaim harian, klaim misi,
/// jawab kuis, tukar saldo) panggil [tampilkanSuksesKonfeti].
///
/// Hormat aksesibilitas: bila pengguna mengaktifkan "kurangi gerakan"
/// (MediaQuery.disableAnimations), kartu tampil langsung tanpa konfeti.

/// Getar seleksi halus - ganti layar / tekan segmen.
void hapticRingan() => HapticFeedback.selectionClick();

/// Getar sukses sedang - aksi penting berhasil (klaim koin, simpan data).
void hapticSukses() => HapticFeedback.mediumImpact();

/// Getar galat berat - aksi gagal / validasi ditolak.
void hapticGagal() => HapticFeedback.heavyImpact();

/// double.clamp mengembalikan num; helper ini mengembalikan double.
double klem(double nilai, double bawah, double atas) {
  if (nilai < bawah) return bawah;
  if (nilai > atas) return atas;
  return nilai;
}

/// Tampilkan overlay sukses: latar suram, kartu pop-in dengan lingkaran
/// hijau + centang, tembakan konfeti palet Livora, tutup otomatis 2,3 detik.
/// Tap di mana pun menutup lebih cepat.
void tampilkanSuksesKonfeti(
  BuildContext context, {
  required String judul,
  String? penjelas,
  Duration tampil = const Duration(milliseconds: 2300),
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry entri;
  entri = OverlayEntry(
    builder: (_) => _KartuSukses(
      judul: judul,
      penjelas: penjelas,
      tampil: tampil,
      onSelai: () {
        if (entri.mounted) entri.remove();
      },
    ),
  );
  overlay.insert(entri);
}

class _KartuSukses extends StatefulWidget {
  const _KartuSukses({
    required this.judul,
    required this.penjelas,
    required this.tampil,
    required this.onSelai,
  });

  final String judul;
  final String? penjelas;
  final Duration tampil;
  final VoidCallback onSelai;

  @override
  State<_KartuSukses> createState() => _KartuSuksesState();
}

class _KartuSuksesState extends State<_KartuSukses>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pandu = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..forward();

  Timer? _timer;

  // Aksesibilitas: bila kurangi-gerakan aktif, kartu tampil statis.
  late final bool _kurangiGerakan = MediaQuery.of(context).disableAnimations;

  // Konfeti: posisi deterministik per indeks (bibit tetap) agar murni & stabil.
  late final List<_Serpihan> _serpihan = List.generate(14, (i) {
    final acak = Random(i * 977 + 13);
    final sudut = (i / 14) * 2 * pi + acak.nextDouble() * 0.5;
    final jarak = 62.0 + acak.nextDouble() * 46.0;
    return _Serpihan(
      warna: _warnaKonfeti[i % _warnaKonfeti.length],
      lebar: 4.5 + acak.nextDouble() * 3.5,
      tinggi: 8 + acak.nextDouble() * 5,
      dx: cos(sudut) * jarak,
      dy: sin(sudut) * jarak + 34,
      putar: (acak.nextDouble() * 2 - 1) * 5.2,
    );
  });

  static List<Color> _warnaKonfeti = [
    LivoraTheme.hijau,
    Color(0xFF4C9A50),
    LivoraTheme.koin,
    LivoraTheme.hijauMuda,
    Color(0xFFCFE3CF),
    LivoraTheme.koinTeks,
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.tampil, widget.onSelai);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pandu.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_kurangiGerakan) {
      // Tanpa gerakan: kartu langsung tampil, tetap bisa ditutup dengan tap.
      return _pembawa(
        color: Colors.black.withValues(alpha: 0.42),
        anak: _kartu(1.0),
      );
    }

    final masukLatar = CurvedAnimation(
      parent: _pandu,
      curve: const Interval(0.0, 0.2),
    );
    final pop = CurvedAnimation(parent: _pandu, curve: Curves.easeOutBack);
    final centang = CurvedAnimation(
      parent: _pandu,
      curve: const Interval(0.12, 0.42, curve: Curves.easeInOut),
    );

    return _pembawa(
      builder: (context) {
        return Container(
          color: Colors.black.withValues(alpha: 0.42 * masukLatar.value),
          alignment: Alignment.center,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Konfeti: ledak keluar cepat, lalu jatuh dan memudar.
              for (final s in _serpihan) _serpihanWidget(s),
              // Kartu pop (easeOutBack melebihi 1 sekali = "bouncing".
              Transform.scale(
                scale: pop.value,
                child: _kartu(centang.value),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Pembungkus Material + tap-to-tutup.
  Widget _pembawa({
    Widget? anak,
    Widget Function(BuildContext)? builder,
    Color color = Colors.transparent,
  }) {
    return Material(
      type: MaterialType.transparency,
      child: GestureDetector(
        onTap: widget.onSelai,
        behavior: HitTestBehavior.opaque,
        child: Container(
          color: color,
          alignment: Alignment.center,
          child: builder != null ? builder(context) : anak,
        ),
      ),
    );
  }

  Widget _serpihanWidget(_Serpihan s) {
    final t = _pandu.value;
    if (t <= 0) return const SizedBox.shrink();

    final ledak = Curves.easeOutCubic.transform(klem(t / 0.55, 0, 1));
    final jatuh = Curves.easeInQuad.transform(klem((t - 0.55) / 0.45, 0, 1));
    final memudar = 1.0 - jatuh;

    return Positioned(
      width: s.lebar,
      height: s.tinggi,
      child: Transform.translate(
        offset: Offset(s.dx * ledak, s.dy * ledak + jatuh * 56),
        child: Transform.rotate(
          angle: s.putar * t,
          child: Opacity(
            opacity: klem(memudar, 0, 1),
            child: Container(
              decoration: BoxDecoration(
                color: s.warna,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Kartu putih sukses. [kecerahan] 0..1 mengatur kemunculan centang.
  Widget _kartu(double kecerahan) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 48),
      padding: const EdgeInsets.fromLTRB(26, 26, 26, 22),
      decoration: BoxDecoration(
        color: LivoraTheme.permukaan,
        borderRadius: BorderRadius.circular(LivoraTheme.radiusXl),
        boxShadow: LivoraTheme.bayanganKartu(),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: LivoraTheme.hijauTombol,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_rounded,
              size: 34,
              color: kecerahan > 0.05
                  ? Colors.white.withValues(
                      alpha: klem(kecerahan, 0.2, 1.0),
                    )
                  : Colors.transparent,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            widget.judul,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: LivoraTheme.teks,
              letterSpacing: -0.2,
            ),
          ),
          if (widget.penjelas != null) ...[
            const SizedBox(height: 5),
            Text(
              widget.penjelas!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: LivoraTheme.teksSekunder,
                height: 1.45,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Serpihan {
  const _Serpihan({
    required this.warna,
    required this.lebar,
    required this.tinggi,
    required this.dx,
    required this.dy,
    required this.putar,
  });

  final Color warna;
  final double lebar;
  final double tinggi;
  final double dx;
  final double dy;
  final double putar;
}
