import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Notifier pilihan tampilan: didengar MaterialApp agar tema berganti segera
/// setelah member memilih terang, gelap, atau ikut sistem.
final ValueNotifier<ModeTampilan> modeTampilanBerubah = ValueNotifier(
  ModeTampilan.terang,
);

/// Palet Livora untuk satu mode tampilan.
///
/// Nilai terang dipertahankan sama dengan desain sebelumnya. Nilai gelap
/// memakai latar hijau-hitam dengan aksen hijau terang agar teks tetap
/// terbaca dan karakter lingkungan Livora tidak hilang.
class _Palet {
  const _Palet({
    required this.hijau,
    required this.hijauTombol,
    required this.hijauHero,
    required this.hijauTua,
    required this.kartuHijauTua,
    required this.diAtasPutih,
    required this.hijauMuda,
    required this.koin,
    required this.koinLatar,
    required this.koinTeks,
    required this.diAtasKoin,
    required this.teks,
    required this.teksSekunder,
    required this.teksPucat,
    required this.teksKartuHijau,
    required this.garis,
    required this.latar,
    required this.permukaan,
    required this.bahaya,
    required this.bahayaMuda,
    required this.peringatan,
    required this.info,
    required this.snackBar,
  });

  final Color hijau;
  final Color hijauTombol;
  final Color hijauHero;
  final Color hijauTua;
  final Color kartuHijauTua;
  final Color diAtasPutih;
  final Color hijauMuda;
  final Color koin;
  final Color koinLatar;
  final Color koinTeks;
  final Color diAtasKoin;
  final Color teks;
  final Color teksSekunder;
  final Color teksPucat;
  final Color teksKartuHijau;
  final Color garis;
  final Color latar;
  final Color permukaan;
  final Color bahaya;
  final Color bahayaMuda;
  final Color peringatan;
  final Color info;
  final Color snackBar;
}

const _terang = _Palet(
  hijau: Color(0xFF16A34A),
  hijauTombol: Color(0xFF16A34A),
  hijauHero: Color(0xFF1E9E52),
  hijauTua: Color(0xFF15803D),
  kartuHijauTua: Color(0xFF15803D),
  diAtasPutih: Color(0xFF15803D),
  hijauMuda: Color(0xFFE8F8EE),
  koin: Color(0xFFF9A825),
  koinLatar: Color(0xFFFFF4D6),
  koinTeks: Color(0xFF9A5B00),
  diAtasKoin: Color(0xFF3E2A00),
  teks: Color(0xFF17291A),
  teksSekunder: Color(0xFF5C6E60),
  teksPucat: Color(0xFF94A698),
  teksKartuHijau: Color(0xFFD9F7E4),
  garis: Color(0xFFE3ECE5),
  latar: Color(0xFFF7FAF7),
  permukaan: Colors.white,
  bahaya: Color(0xFFC62828),
  bahayaMuda: Color(0xFFFBEDEC),
  peringatan: Color(0xFFEF6C00),
  info: Color(0xFF2563EB),
  snackBar: Color(0xFF17291A),
);

const _gelap = _Palet(
  hijau: Color(0xFF7BD489),
  hijauTombol: Color(0xFF357F3B),
  hijauHero: Color(0xFF142A18),
  hijauTua: Color(0xFFA9E0B0),
  kartuHijauTua: Color(0xFF1B3A22),
  diAtasPutih: Color(0xFF1E4B21),
  hijauMuda: Color(0xFF1E3324),
  koin: Color(0xFFFFC857),
  koinLatar: Color(0xFF3A2E12),
  koinTeks: Color(0xFFFFD37A),
  diAtasKoin: Color(0xFF3E2A00),
  teks: Color(0xFFE9F1E9),
  teksSekunder: Color(0xFFB2C2B5),
  teksPucat: Color(0xFF84968A),
  teksKartuHijau: Color(0xFFBFD8C2),
  garis: Color(0xFF2A382E),
  latar: Color(0xFF0F1611),
  permukaan: Color(0xFF17211A),
  bahaya: Color(0xFFFF6B6B),
  bahayaMuda: Color(0xFF3A1A1A),
  peringatan: Color(0xFFFFA94D),
  info: Color(0xFF74A8FF),
  snackBar: Color(0xFF24352A),
);

/// Pilihan tampilan yang bisa diatur member dari halaman Pengaturan.
enum ModeTampilan {
  /// Ikut pengaturan terang/gelap milik HP.
  sistem,

  /// Selalu terang.
  terang,

  /// Selalu gelap.
  gelap,
}

/// Tema Livora.
///
/// Warna dibaca lewat getter agar satu nama token bisa menyesuaikan mode
/// terang dan gelap tanpa mengganti ratusan pemakaian di layar. Mode aktif
/// diatur dari [MaterialApp.builder] setiap kali tema sistem berubah.
class LivoraTheme {
  LivoraTheme._();

  static Brightness _mode = Brightness.light;

  /// Kunci penyimpanan pilihan tampilan di SharedPreferences.
  static const String kunciModeTampilan = 'mode_tampilan';

  /// Nilai [ThemeMode] untuk dipasang di MaterialApp.
  static ThemeMode themeMode(ModeTampilan mode) {
    switch (mode) {
      case ModeTampilan.terang:
        return ThemeMode.light;
      case ModeTampilan.gelap:
        return ThemeMode.dark;
      case ModeTampilan.sistem:
        return ThemeMode.system;
    }
  }

  /// Baca pilihan tampilan tersimpan. Tanpa pilihan tersimpan, pakai terang.
  static Future<ModeTampilan> bacaModeTampilan() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return _dariTeks(prefs.getString(kunciModeTampilan));
    } catch (_) {
      // Penyimpanan gagal dibaca bukan alasan menggagalkan aplikasi.
      return ModeTampilan.terang;
    }
  }

  /// Simpan pilihan tampilan lalu beri tahu aplikasi agar langsung berganti.
  static Future<void> simpanModeTampilan(ModeTampilan mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kunciModeTampilan, mode.name);
    } catch (_) {
      // Gagal menyimpan tidak boleh memblokir perubahan tampilan.
    }
    modeTampilanBerubah.value = mode;
  }

  static ModeTampilan _dariTeks(String? teks) {
    switch (teks) {
      case 'sistem':
        return ModeTampilan.sistem;
      case 'gelap':
        return ModeTampilan.gelap;
      default:
        return ModeTampilan.terang;
    }
  }

  /// Dipanggil sebelum subtree dibangun ulang saat mode sistem berubah.
  static void gunakan(Brightness brightness) {
    _mode = brightness;
  }

  static _Palet get _p => _mode == Brightness.dark ? _gelap : _terang;

  // Hijau solid, ikon, indikator, dan aksen teks.
  static Color get hijau => _p.hijau;
  // Latar tombol utama, tetap gelap agar teks putih terbaca di dua mode.
  static Color get hijauTombol => _p.hijauTombol;
  // Hero solid, header beranda/halaman.
  static Color get hijauHero => _p.hijauHero;
  // Hijau tua, teks kontras di atas terang.
  static Color get hijauTua => _p.hijauTua;
  // Kartu hijau tua di dalam hero, teksnya putih.
  static Color get kartuHijauTua => _p.kartuHijauTua;
  // Teks hijau tua untuk tombol putih.
  static Color get diAtasPutih => _p.diAtasPutih;
  // Hijau sangat muda, latar ikon/lencana status.
  static Color get hijauMuda => _p.hijauMuda;
  // Aksen kuning koin (satu-satunya aksen).
  static Color get koin => _p.koin;
  static Color get koinLatar => _p.koinLatar;
  static Color get koinTeks => _p.koinTeks;
  static Color get diAtasKoin => _p.diAtasKoin;
  // Netral.
  static Color get teks => _p.teks;
  static Color get teksSekunder => _p.teksSekunder;
  static Color get teksPucat => _p.teksPucat;
  static Color get teksKartuHijau => _p.teksKartuHijau;
  static Color get garis => _p.garis;
  static Color get latar => _p.latar;
  static Color get permukaan => _p.permukaan;
  static Color get bahaya => _p.bahaya;
  static Color get bahayaMuda => _p.bahayaMuda;
  static Color get peringatan => _p.peringatan;
  static Color get info => _p.info;
  static Color get snackBar => _p.snackBar;

  static const double radiusKecil = 8;
  static const double radiusSedang = 12;
  static const double radiusBesar = 16;
  static const double radiusXl = 22;

  // Warna kertas struk. Struk selalu putih, jadi teks dan garisnya memakai
  // palet terang tetap agar tetap terbaca saat aplikasi memakai tema gelap.
  static const Color kertas = Colors.white;
  static const Color kertasLatar = Color(0xFFF7FAF7);
  static const Color kertasTeks = Color(0xFF17291A);
  static const Color kertasTeksSekunder = Color(0xFF5C6E60);
  static const Color kertasTeksPucat = Color(0xFF94A698);
  static const Color kertasHijau = Color(0xFF15803D);
  static const Color kertasHijauMuda = Color(0xFFE8F8EE);
  static const Color kertasGaris = Color(0xFFE3ECE5);

  /// Bayangan halus untuk kartu premium (ganti border tua).
  static List<BoxShadow> bayanganKartu([Color? warna]) {
    final gelap = _mode == Brightness.dark;
    return [
      BoxShadow(
        color: gelap
            ? Colors.black.withValues(alpha: 0.38)
            : (warna ?? const Color(0xFF17291A)).withValues(alpha: 0.06),
        blurRadius: gelap ? 18 : 14,
        offset: const Offset(0, 4),
      ),
    ];
  }

  static const String fontFamily = 'PlusJakartaSans';

  static ThemeData get light => _tema(_terang, Brightness.light);

  static ThemeData get dark => _tema(_gelap, Brightness.dark);

  static ThemeData _tema(_Palet p, Brightness brightness) {
    final skema = ColorScheme.fromSeed(
      seedColor: p.hijau,
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: skema,
      scaffoldBackgroundColor: p.latar,
      splashFactory: InkSplash.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: p.permukaan,
        foregroundColor: p.teks,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: p.teks,
        ),
        shape: Border(bottom: BorderSide(color: p.garis)),
      ),
      cardTheme: CardThemeData(
        color: p.permukaan,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusBesar),
          side: BorderSide(color: p.garis),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.garis, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.hijauTombol,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(64, 46),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSedang),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.hijauTua,
          elevation: 0,
          minimumSize: const Size(64, 46),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          side: BorderSide(color: p.hijau),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSedang),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.hijauTua,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.permukaan,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSedang),
          borderSide: BorderSide(color: p.garis),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSedang),
          borderSide: BorderSide(color: p.garis),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSedang),
          borderSide: BorderSide(color: p.hijau, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSedang),
          borderSide: BorderSide(color: p.bahaya),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSedang),
          borderSide: BorderSide(color: p.bahaya, width: 1.5),
        ),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          color: p.teksSekunder,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.permukaan,
        indicatorColor: p.hijauMuda,
        elevation: 0,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final terpilih = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 11.5,
            fontWeight: terpilih ? FontWeight.w700 : FontWeight.w500,
            color: terpilih ? p.hijauTua : p.teksSekunder,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final terpilih = states.contains(WidgetState.selected);
          return IconThemeData(color: terpilih ? p.hijauTua : p.teksSekunder);
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.permukaan,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusBesar),
          side: BorderSide(color: p.garis),
        ),
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: p.teks,
        ),
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          height: 1.5,
          color: p.teksSekunder,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.snackBar,
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 13.5,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSedang),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.hijauTombol;
          return null;
        }),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusKecil),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.hijau),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.hijauTombol;
          return p.teksPucat;
        }),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.permukaan,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(radiusBesar),
          ),
        ),
      ),
    );
  }
}
