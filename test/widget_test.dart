import 'package:flutter_test/flutter_test.dart';

import 'package:livora_mobile/core/format.dart';

void main() {
  group('formatKoin (bulat tanpa desimal)', () {
    test('angka bulat tampil tanpa desimal', () {
      expect(formatKoin(1250), '1.250');
      expect(formatKoin(10), '10');
      expect(formatKoin(999), '999');
    });

    test('desimal dipertahankan bila ada pecahan', () {
      expect(formatKoin(1250.5), '1.250,50');
      expect(formatKoin(0.05), '0,05');
      expect(formatKoin(99.99), '99,99');
      expect(formatKoin('250.00'), '250');
    });

    test('nol tampil tanpa desimal', () {
      expect(formatKoin(0), '0');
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
      expect(labelStatusReward('diproses'), 'Sedang Diproses');
      expect(labelStatusReward('kedaluwarsa'), 'Kedaluwarsa');
      expect(labelStatusReward('gagal'), 'Gagal');
    });
  });
}
