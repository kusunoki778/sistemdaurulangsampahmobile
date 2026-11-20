import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livora_mobile/widgets/kalender_klaim.dart';

void main() {
  group('StatusKlaimHarian', () {
    test('siklus baru menyorot Hari 1 dengan kalender kosong', () {
      final status = StatusKlaimHarian.dari({
        'already_claimed': false,
        'hari_berikutnya': 1,
        'koin_besok': 10,
        'koin_diperoleh_hari_ini': null,
        'terisi_siklus': 0,
        'hadiah_mingguan': [10, 15, 20, 25, 30, 35, 50],
      });

      expect(status.sudahKlaim, isFalse);
      expect(status.hariAktif, 1);
      expect(status.hariDisorot, 1);
      expect(status.terisi, 0);
      expect(status.koinBerikutnya, 10);
      expect(status.hadiah.length, 7);
    });

    test('setelah klaim tidak ada hari yang disorot', () {
      final status = StatusKlaimHarian.dari({
        'already_claimed': true,
        'hari_berikutnya': 4,
        'koin_besok': 25,
        'koin_diperoleh_hari_ini': 20,
        'terisi_siklus': 3,
      });

      expect(status.sudahKlaim, isTrue);
      expect(status.hariAktif, 4);
      expect(status.hariDisorot, isNull);
      expect(status.terisi, 3);
      expect(status.koinDiperolehHariIni, 20);
      expect(status.koinBerikutnya, 25);
    });

    test('siklus 7 hari selesai kembali ke kalender kosong', () {
      final status = StatusKlaimHarian.dari({
        'already_claimed': false,
        'hari_berikutnya': 1,
        'koin_besok': 10,
        'terisi_siklus': 7,
      });

      expect(status.terisi, 0);
      expect(status.hariAktif, 1);
      expect(status.hariDisorot, 1);
    });

    test('angka string dari JSON tetap terbaca', () {
      final status = StatusKlaimHarian.dari({
        'already_claimed': false,
        'hari_berikutnya': '2',
        'koin_besok': '15.00',
        'terisi_siklus': '1',
      });

      expect(status.hariAktif, 2);
      expect(status.koinBerikutnya, 15);
      expect(status.terisi, 1);
      expect(status.hadiah, [10, 15, 20, 25, 30, 35, 50]);
    });
  });

  testWidgets('kalender menampilkan 7 hari tanpa overflow di layar sempit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final status = StatusKlaimHarian.dari({
      'already_claimed': false,
      'hari_berikutnya': 3,
      'koin_besok': 20,
      'terisi_siklus': 2,
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: KalenderKlaimMingguan(status: status),
          ),
        ),
      ),
    );

    for (var hari = 1; hari <= 7; hari++) {
      expect(find.text('H$hari'), findsOneWidget);
    }
    expect(find.text('10'), findsOneWidget);
    expect(find.text('50'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final semantics = tester.getSemantics(
      find.bySemanticsLabel('Hari 3, 20 koin, bisa diklaim hari ini'),
    );
    expect(semantics.label, contains('Hari 3'));
  });
}
