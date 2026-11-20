import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';

/// Tafsiran tunggal status klaim harian dari `/daily-login/status`.
///
/// Popup beranda dan kartu Pengaturan wajib memakai kelas ini supaya aturan
/// siklus 7 hari tidak berbeda antar layar: hari aktif selalu 1..7, kotak
/// terisi dihitung ulang saat siklus lama selesai, dan hadiah per hari tetap
/// sinkron dengan backend.
class StatusKlaimHarian {
  const StatusKlaimHarian({
    required this.sudahKlaim,
    required this.hariAktif,
    required this.koinBerikutnya,
    required this.koinDiperolehHariIni,
    required this.hadiah,
    required this.terisi,
  });

  factory StatusKlaimHarian.dari(Map<String, dynamic> data) {
    final mentahHadiah = data['hadiah_mingguan'];
    final hadiah = mentahHadiah is List && mentahHadiah.isNotEmpty
        ? mentahHadiah
        : const <dynamic>[10, 15, 20, 25, 30, 35, 50];

    final sudahKlaim = data['already_claimed'] == true;
    final hariMentah = numDari(data['hari_berikutnya']).toInt();
    final terisiMentah = numDari(data['terisi_siklus']).toInt().clamp(0, 7);

    return StatusKlaimHarian(
      sudahKlaim: sudahKlaim,
      hariAktif: hariMentah >= 1 && hariMentah <= 7 ? hariMentah : 1,
      koinBerikutnya: numDari(data['koin_besok']),
      koinDiperolehHariIni: numDari(data['koin_diperoleh_hari_ini']),
      hadiah: hadiah,
      // Siklus 7 hari selesai tetapi hari ini belum klaim = siklus baru:
      // kalender mulai kosong lagi dengan Hari 1 disorot.
      terisi: !sudahKlaim && terisiMentah >= 7 ? 0 : terisiMentah,
    );
  }

  final bool sudahKlaim;

  /// Posisi yang menunggu diklaim hari ini (1..7).
  final int hariAktif;
  final double koinBerikutnya;
  final double koinDiperolehHariIni;
  final List<dynamic> hadiah;

  /// Kotak yang sudah terisi pada siklus berjalan (0..7).
  final int terisi;

  /// Hari yang disorot sebagai target klaim, null bila sudah klaim.
  int? get hariDisorot => sudahKlaim ? null : hariAktif;
}

/// Tangga hadiah login 7 hari: kotak terisi, kotak aktif, dan sisa hari.
class KalenderKlaimMingguan extends StatelessWidget {
  const KalenderKlaimMingguan({
    super.key,
    required this.status,
    this.spasi = 5,
  });

  final StatusKlaimHarian status;
  final double spasi;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: spasi,
      children: [
        for (var posisi = 1; posisi <= 7; posisi++)
          Expanded(
            child: _KotakHari(
              posisi: posisi,
              nilai: posisi <= status.hadiah.length
                  ? numDari(status.hadiah[posisi - 1])
                  : 0,
              terisi: posisi <= status.terisi,
              berikutnya: status.hariDisorot == posisi,
            ),
          ),
      ],
    );
  }
}

class _KotakHari extends StatelessWidget {
  const _KotakHari({
    required this.posisi,
    required this.nilai,
    required this.terisi,
    required this.berikutnya,
  });

  final int posisi;
  final double nilai;
  final bool terisi;
  final bool berikutnya;

  @override
  Widget build(BuildContext context) {
    final warnaIsi = terisi
        ? LivoraTheme.koin
        : berikutnya
        ? Colors.white
        : LivoraTheme.permukaan;
    final keterangan = terisi
        ? 'sudah diklaim'
        : berikutnya
        ? 'bisa diklaim hari ini'
        : 'belum terbuka';

    return Semantics(
      label: 'Hari $posisi, ${formatKoin(nilai)} koin, $keterangan',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
        decoration: BoxDecoration(
          color: warnaIsi,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: berikutnya
                ? LivoraTheme.koin
                : terisi
                ? Colors.transparent
                : LivoraTheme.garis,
            width: berikutnya ? 1.6 : 1,
          ),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (terisi) ...[
                  Icon(Icons.check_rounded, size: 11, color: LivoraTheme.diAtasKoin),
                  const SizedBox(width: 2),
                ],
                Text(
                  'H$posisi',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: terisi
                        ? LivoraTheme.diAtasKoin
                        : berikutnya
                        ? LivoraTheme.teks
                        : LivoraTheme.teksPucat,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              formatKoin(nilai),
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                color: terisi
                    ? LivoraTheme.diAtasKoin
                    : berikutnya
                    ? LivoraTheme.koin
                    : LivoraTheme.teksPucat,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
