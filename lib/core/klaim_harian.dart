import 'package:flutter/foundation.dart';

/// Sinyal bahwa status klaim harian berubah di layar lain.
///
/// Popup beranda dan kartu Pengaturan membaca endpoint yang sama. Setelah
/// klaim berhasil di satu layar, layar lain harus memuat ulang status supaya
/// tidak menawarkan klaim yang sebenarnya sudah selesai.
final ValueNotifier<int> statusKlaimHarianBerubah = ValueNotifier<int>(0);

void tandaiStatusKlaimHarianBerubah() {
  statusKlaimHarianBerubah.value++;
}
