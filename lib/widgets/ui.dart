import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Widget UI umum yang dipakai lintas layar.

/// Kerangka layar saat data pertama kali dimuat.
///
/// Memakai blok skeleton berdenyut, bukan spinner di tengah layar kosong:
/// pengguna langsung melihat bentuk halaman yang akan muncul sehingga
/// perpindahan ke data asli terasa lebih tenang.
class Memuat extends StatelessWidget {
  const Memuat({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memuat data',
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                SkeletonBlok(lebar: 44, tinggi: 44, radius: 14),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBlok(lebar: double.infinity, tinggi: 13),
                      SizedBox(height: 8),
                      FractionallySizedBox(
                        widthFactor: 0.55,
                        alignment: Alignment.centerLeft,
                        child: SkeletonBlok(
                          lebar: double.infinity,
                          tinggi: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            const SkeletonBlok(
              lebar: double.infinity,
              tinggi: 108,
              radius: 18,
            ),
            const SizedBox(height: 16),
            const Row(
              spacing: 10,
              children: [
                Expanded(
                  child: SkeletonBlok(
                    lebar: double.infinity,
                    tinggi: 66,
                    radius: 14,
                  ),
                ),
                Expanded(
                  child: SkeletonBlok(
                    lebar: double.infinity,
                    tinggi: 66,
                    radius: 14,
                  ),
                ),
                Expanded(
                  child: SkeletonBlok(
                    lebar: double.infinity,
                    tinggi: 66,
                    radius: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const SkeletonBlok(lebar: 120, tinggi: 12),
            const SizedBox(height: 14),
            for (var i = 0; i < 3; i++) ...[
              Row(
                children: [
                  const SkeletonBlok(lebar: 38, tinggi: 38, radius: 12),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SkeletonBlok(
                          lebar: double.infinity,
                          tinggi: 12,
                        ),
                        const SizedBox(height: 8),
                        FractionallySizedBox(
                          widthFactor: i.isEven ? 0.6 : 0.42,
                          alignment: Alignment.centerLeft,
                          child: const SkeletonBlok(
                            lebar: double.infinity,
                            tinggi: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
            ],
          ],
        ),
      ),
    );
  }
}

/// Blok skeleton berdenyut, pengganti spinner saat data masih dimuat
/// (pasangan `denyutSkeleton` di CMS). Bila pengguna mengaktifkan
/// "kurangi gerakan", blok tampil statis tanpa denyut.
class SkeletonBlok extends StatefulWidget {
  const SkeletonBlok({
    super.key,
    this.lebar,
    this.tinggi = 14,
    this.radius,
  });

  /// Bila null, memenuhi lebar induk (harus berada di dalam keluasan lebar).
  final double? lebar;
  final double tinggi;
  final double? radius;

  @override
  State<SkeletonBlok> createState() => _SkeletonBlokState();
}

class _SkeletonBlokState extends State<SkeletonBlok>
    with SingleTickerProviderStateMixin {
  late final AnimationController _cont = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  late final bool _kurangiGerakan = MediaQuery.of(context).disableAnimations;

  @override
  void dispose() {
    _cont.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bentuk = BorderRadius.circular(widget.radius ?? widget.tinggi / 2);

    if (_kurangiGerakan) {
      return Container(
        width: widget.lebar,
        height: widget.tinggi,
        decoration: BoxDecoration(
          color: LivoraTheme.garis,
          borderRadius: bentuk,
        ),
      );
    }

    return AnimatedBuilder(
      animation: _cont,
      builder: (context, _) {
        return Container(
          width: widget.lebar,
          height: widget.tinggi,
          decoration: BoxDecoration(
            color: LivoraTheme.garis.withValues(
              alpha: 0.55 + _cont.value * 0.45,
            ),
            borderRadius: bentuk,
          ),
        );
      },
    );
  }
}

/// Baris skeleton siap pakai untuk daftar: kartu ringkas dengan ikon,
/// judul, dan subjudul yang berdenyut. Lebar subjudul bervariasi
/// deterministik per indeks supaya tidak terlihat seperti blok seragam.
class BarisSkeleton extends StatelessWidget {
  const BarisSkeleton({
    super.key,
    this.jumlahBaris = 4,
    this.tinggiBaris = 13,
    this.jarak = 12,
    this.padding = const EdgeInsets.all(16),
  });

  final int jumlahBaris;
  final double tinggiBaris;
  final double jarak;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        children: List.generate(jumlahBaris, (i) {
          final persen = 0.52 + ((i * 37 + 13) % 36) / 100;
          final faktor = persen.clamp(0.05, 1.0).toDouble();
          return Padding(
            padding: EdgeInsets.only(bottom: i == jumlahBaris - 1 ? 0 : jarak),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: LivoraTheme.permukaan,
                borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
                border: Border.all(color: LivoraTheme.garis),
              ),
              child: Row(
                children: [
                  const SkeletonBlok(lebar: 38, tinggi: 38, radius: 12),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBlok(
                          lebar: double.infinity,
                          tinggi: tinggiBaris,
                        ),
                        const SizedBox(height: 8),
                        FractionallySizedBox(
                          widthFactor: faktor,
                          alignment: Alignment.centerLeft,
                          child: const SkeletonBlok(
                            lebar: double.infinity,
                            tinggi: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Tampilan galat dengan tombol coba lagi.
class TampilanGalat extends StatelessWidget {
  const TampilanGalat({super.key, required this.pesan, this.onCobaLagi});

  final String pesan;
  final VoidCallback? onCobaLagi;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 40,
              color: LivoraTheme.peringatan,
            ),
            const SizedBox(height: 12),
            Text(
              pesan,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: LivoraTheme.teksSekunder,
                height: 1.5,
              ),
            ),
            if (onCobaLagi != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onCobaLagi,
                child: const Text('Coba Lagi'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tampilan kosong.
class TampilanKosong extends StatelessWidget {
  const TampilanKosong({
    super.key,
    required this.pesan,
    this.ikon = Icons.inbox_outlined,
  });

  final String pesan;
  final IconData ikon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 40, color: LivoraTheme.teksPucat),
            const SizedBox(height: 12),
            Text(
              pesan,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: LivoraTheme.teksSekunder,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu section dengan judul dan aksi opsional.
class KartuSection extends StatelessWidget {
  const KartuSection({
    super.key,
    required this.judul,
    required this.child,
    this.aksi,
    this.padding,
  });

  final String judul;
  final Widget child;
  final Widget? aksi;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: padding ?? const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  judul,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: LivoraTheme.teks,
                  ),
                ),
                ?aksi,
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

/// Chip status berwarna.
class ChipStatus extends StatelessWidget {
  const ChipStatus({super.key, required this.label, required this.warna});

  final String label;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(LivoraTheme.radiusKecil),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: warna,
        ),
      ),
    );
  }
}

/// Warna konsisten untuk status transaksi.
Color warnaStatus(String status) {
  switch (status) {
    case 'approved':
    case 'selesai':
    case 'claimed':
      return LivoraTheme.hijau;
    case 'menunggu_konfirmasi':
    case 'pending':
    case 'siap_diambil':
    case 'diproses':
    case 'ongoing':
      return LivoraTheme.peringatan;
    case 'rejected':
    case 'gagal':
    case 'dibatalkan':
      return LivoraTheme.bahaya;
    case 'kedaluwarsa':
    case 'ditolak':
      return LivoraTheme.teksPucat;
    default:
      return LivoraTheme.teksSekunder;
  }
}

/// Snackbar sukses/galat singkat.
void tampilkanSnackbar(
  BuildContext context,
  String pesan, {
  bool galat = false,
}) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(pesan),
      backgroundColor: galat ? LivoraTheme.bahaya : LivoraTheme.teks,
      duration: Duration(milliseconds: galat ? 4000 : 2500),
    ),
  );
}

/// Transisi halaman ala apps teratas (fade-through): halaman lama sedikit
/// memudar, halaman baru masuk dengan fade + naik tipis. Lebih lembut
/// dibanding slide keras bawaan; diterapkan pada semua buka layar beranda.
Route<dynamic> halamanFade(Widget layar) {
  return PageRouteBuilder(
    pageBuilder: (context, animasi, animasiSekunder) => layar,
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (context, animasi, animasiSekunder, anak) {
      final t = CurvedAnimation(parent: animasi, curve: Curves.easeOutCubic);
      final masuk = Tween<double>(begin: 0.0, end: 1.0).animate(t);
      final naik = Tween<Offset>(
        begin: const Offset(0, 0.02),
        end: Offset.zero,
      ).animate(t);

      return FadeTransition(
        opacity: masuk,
        child: SlideTransition(position: naik, child: anak),
      );
    },
  );
}
