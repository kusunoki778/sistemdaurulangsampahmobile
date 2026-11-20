import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livora_mobile/core/theme.dart';

/// Kontras WCAG 2.1: (L1 + 0.05) / (L2 + 0.05).
double _kontras(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
}

void main() {
  test('teks utama dan sekunder lolos kontras AA di latar terang', () {
    expect(_kontras(LivoraTheme.teks, LivoraTheme.permukaan), greaterThan(7));
    expect(
      _kontras(LivoraTheme.teksSekunder, LivoraTheme.permukaan),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _kontras(LivoraTheme.teksSekunder, LivoraTheme.latar),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('teks koin memakai warna gelap di latar krem', () {
    expect(
      _kontras(LivoraTheme.koinTeks, LivoraTheme.koinLatar),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _kontras(LivoraTheme.koinTeks, LivoraTheme.permukaan),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('teks putih di atas hijau utama lolos kontras AA', () {
    expect(
      _kontras(Colors.white, LivoraTheme.hijau),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _kontras(Colors.white, LivoraTheme.hijauTua),
      greaterThanOrEqualTo(4.5),
    );
  });
}
