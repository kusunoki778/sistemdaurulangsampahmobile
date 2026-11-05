import 'package:flutter_test/flutter_test.dart';

import 'package:livora_mobile/core/format.dart';

void main() {
  group('formatKoin (desimal 2 tanpa pembulatan)', () {
    test('angka bulat tetap dua desimal', () {
      expect(formatKoin(1250), '1.250,00');
    });

    test('desimal dipertahankan', () {
      expect(formatKoin(1250.5), '1.250,50');
      expect(formatKoin(0.05), '0,05');
      expect(formatKoin(99.99), '99,99');
    });

    test('nol', () {
      expect(formatKoin(0), '0,00');
    });
  });

  group('formatRupiah', () {
    test('nilai rupiah reward', () {
      expect(formatRupiah(20000), 'Rp 20.000');
    });
  });

  group('formatBerat (kg saja)', () {
    test('berat desimal', () {
      expect(formatBerat(1.5), '1,50 kg');
      expect(formatBerat(12), '12,00 kg');
    });
  });

  group('labelStatusSetor', () {
    test('memetakan status ke Bahasa Indonesia', () {
      expect(labelStatusSetor('menunggu_konfirmasi'), 'Menunggu Konfirmasi');
      expect(labelStatusSetor('approved'), 'Disetujui');
      expect(labelStatusSetor('rejected'), 'Ditolak');
    });
  });

  group('labelStatusReward', () {
    test('memetakan status ke Bahasa Indonesia', () {
      expect(labelStatusReward('diproses'), 'Diproses');
      expect(labelStatusReward('kedaluwarsa'), 'Kedaluwarsa');
      expect(labelStatusReward('gagal'), 'Gagal');
    });
  });
}
