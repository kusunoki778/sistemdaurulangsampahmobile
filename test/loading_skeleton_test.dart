import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livora_mobile/widgets/ui.dart';

void main() {
  testWidgets('Memuat menampilkan skeleton berdenyut tanpa overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Memuat())),
    );

    expect(find.bySemanticsLabel('Memuat data'), findsOneWidget);
    expect(find.byType(SkeletonBlok), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);

    // Biarkan animasi berjalan beberapa frame; pastikan tetap tanpa error.
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.takeException(), isNull);
  });

  testWidgets('BarisSkeleton membentuk kartu daftar', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: BarisSkeleton(jumlahBaris: 3)),
      ),
    );

    // Setiap kartu berisi 3 blok: ikon, judul, dan subjudul.
    expect(find.byType(SkeletonBlok), findsNWidgets(9));
    expect(tester.takeException(), isNull);
  });

  testWidgets('skeleton diam saat pengguna meminta kurangi gerakan', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: SkeletonBlok(lebar: 80, tinggi: 12),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(AnimatedBuilder), findsNothing);
  });
}
