/// Helper format tampilan (Bahasa Indonesia).
/// Koin Livora selalu ditampilkan dengan 2 angka desimal tanpa pembulatan.
library;

String formatKoin(num nilai) {
  final duaDesimal = nilai.toDouble().toStringAsFixed(2);
  final bagian = duaDesimal.split('.');
  return '${_beriTitikRibuan(bagian[0])},${bagian[1]}';
}

String formatRupiah(num nilai) {
  return 'Rp ${_beriTitikRibuan(nilai.round().toString())}';
}

/// Berat hanya dalam kg (tanpa mencampur satuan lain).
String formatBerat(num kg) {
  final duaDesimal = kg.toDouble().toStringAsFixed(2);
  final bagian = duaDesimal.split('.');
  return '${_beriTitikRibuan(bagian[0])},${bagian[1]} kg';
}

String _beriTitikRibuan(String angka) {
  if (angka.length <= 3) return angka;
  final sisa = angka.length % 3;
  final bagian = <String>[];
  var awal = 0;
  if (sisa > 0) {
    bagian.add(angka.substring(0, sisa));
    awal = sisa;
  }
  for (var i = awal; i < angka.length; i += 3) {
    bagian.add(angka.substring(i, i + 3));
  }
  return bagian.join('.');
}

const _namaBulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

String formatTanggal(String? iso) {
  final waktu = DateTime.tryParse(iso ?? '');
  if (waktu == null) return '-';
  return '${waktu.day} ${_namaBulan[waktu.month - 1]} ${waktu.year}';
}

String formatTanggalWaktu(String? iso) {
  final waktu = DateTime.tryParse(iso ?? '');
  if (waktu == null) return '-';
  final jam = waktu.hour.toString().padLeft(2, '0');
  final menit = waktu.minute.toString().padLeft(2, '0');
  return '${waktu.day} ${_namaBulan[waktu.month - 1]} ${waktu.year}, $jam:$menit';
}

/// Label status transaksi setor.
String labelStatusSetor(String status) {
  switch (status) {
    case 'menunggu_konfirmasi':
      return 'Menunggu Konfirmasi';
    case 'approved':
      return 'Disetujui';
    case 'rejected':
      return 'Ditolak';
    case 'pending':
      return 'Menunggu';
    default:
      return status;
  }
}

/// Label status permintaan reward.
String labelStatusReward(String status) {
  switch (status) {
    case 'siap_diambil':
      return 'Siap Diambil';
    case 'diproses':
      return 'Diproses';
    case 'selesai':
      return 'Selesai';
    case 'ditolak':
      return 'Ditolak';
    case 'gagal':
      return 'Gagal';
    case 'kedaluwarsa':
      return 'Kedaluwarsa';
    case 'dibatalkan':
      return 'Dibatalkan';
    default:
      return status;
  }
}
