import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Widget UI umum yang dipakai lintas layar.

/// Indikator memuat di tengah layar.
class Memuat extends StatelessWidget {
  const Memuat({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: CircularProgressIndicator(),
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
            const Icon(Icons.error_outline, size: 40, color: LivoraTheme.peringatan),
            const SizedBox(height: 12),
            Text(
              pesan,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: LivoraTheme.teksSekunder, height: 1.5),
            ),
            if (onCobaLagi != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onCobaLagi, child: const Text('Coba Lagi')),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tampilan kosong.
class TampilanKosong extends StatelessWidget {
  const TampilanKosong({super.key, required this.pesan, this.ikon = Icons.inbox_outlined});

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
              style: const TextStyle(fontSize: 14, color: LivoraTheme.teksSekunder),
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
                  style: const TextStyle(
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
void tampilkanSnackbar(BuildContext context, String pesan, {bool galat = false}) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(pesan),
      backgroundColor: galat ? LivoraTheme.bahaya : LivoraTheme.teks,
      duration: Duration(milliseconds: galat ? 4000 : 2500),
    ),
  );
}
