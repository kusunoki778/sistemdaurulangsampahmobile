/// Helper format tampilan (Bahasa Indonesia).
///
/// Koin Livora disimpan sebagai decimal. Untuk tampilan, pecahan hanya
/// ditampilkan bila memang ada nilainya, supaya angka bulat seperti 250 tidak
/// tampil sebagai "250,00" (dulu bikin teks meluber di kotak sempit).
library;

/// Ubah nilai dari API jadi [num] dengan aman.
///
/// Kolom decimal di Laravel dikirim sebagai String ("120.00"), bukan angka,
/// cast langsung `as num` memicu TypeError dan membuat layar kosong/abu.
/// Fungsi ini menerima num maupun String dan selalu menghasilkan angka.
double numDari(Object? nilai) {
  if (nilai is num) return nilai.toDouble();
  return double.tryParse('${nilai ?? 0}') ?? 0;
}

String formatKoin(Object? nilai) {
  final angka = numDari(nilai);

  // Angka bulat dipakai apa adanya: 250 koin, bukan 250,00 koin.
  if (angka == angka.roundToDouble()) {
    return _beriTitikRibuan(angka.abs().round().toString());
  }

  final duaDesimal = angka.toStringAsFixed(2);
  final bagian = duaDesimal.split('.');
  final depan = _beriTitikRibuan(bagian[0].replaceAll('-', ''));
  return '${angka < 0 ? '-' : ''}$depan,${bagian[1]}';
}

String formatRupiah(Object? nilai) {
  return 'Rp ${_beriTitikRibuan(numDari(nilai).round().toString())}';
}

/// Berat hanya dalam kg (tanpa mencampur satuan lain).
String formatBerat(Object? kg) {
  final duaDesimal = numDari(kg).toStringAsFixed(2);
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
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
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
      return 'Menunggu Verifikasi';
    default:
      return 'Menunggu Pembaruan';
  }
}

/// Label status permintaan reward.
String labelStatusReward(String status) {
  switch (status) {
    case 'siap_diambil':
      return 'Siap Diambil';
    case 'diproses':
      return 'Sedang Diproses';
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
      return 'Menunggu Pembaruan';
  }
}
