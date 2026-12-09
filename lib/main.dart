import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/api_client.dart';
import 'core/notifikasi.dart';
import 'core/theme.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final sudahLogin = await ApiClient.punyaSesi();
  // Pilihan tampilan tersimpan dibaca sebelum layar pertama dibuka supaya
  // aplikasi tidak berkedip terang lalu berubah gelap.
  modeTampilanBerubah.value = await LivoraTheme.bacaModeTampilan();
  // Firebase/FCM disiapkan sejak tukaran supaya token terdaftar segera.
  try {
    await siapkanFirebase();
  } catch (_) {
    // SDK Firebase gagal (mis. google-services.json salah), app tetap jalan.
  }
  runApp(LivoraApp(sudahLogin: sudahLogin));
}

class LivoraApp extends StatelessWidget {
  const LivoraApp({super.key, required this.sudahLogin});

  final bool sudahLogin;

  @override
  Widget build(BuildContext context) {
    // Pilihan tampilan member (terang, gelap, ikut sistem) berlaku seketika
    // karena ValueListenableBuilder membangun ulang MaterialApp saat berubah.
    return ValueListenableBuilder<ModeTampilan>(
      valueListenable: modeTampilanBerubah,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'Livora',
          debugShowCheckedModeBanner: false,
          theme: LivoraTheme.light,
          darkTheme: LivoraTheme.dark,
          themeMode: LivoraTheme.themeMode(mode),
          // Palet Livora dipilih dari mode aktif. KeyedSubtree memaksa seluruh
          // layar dibangun ulang saat mode terang/gelap berganti, karena warna
          // dibaca lewat getter statis, bukan Theme.of di setiap widget.
          builder: (context, child) {
            final brightness = Theme.of(context).brightness;
            LivoraTheme.gunakan(brightness);
            final gelap = brightness == Brightness.dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness:
                    gelap ? Brightness.light : Brightness.dark,
                statusBarBrightness:
                    gelap ? Brightness.dark : Brightness.light,
              ),
              child: KeyedSubtree(
                key: ValueKey(brightness),
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
          initialRoute: sudahLogin ? '/home' : '/login',
          routes: {
            '/login': (context) => const LoginScreen(),
            '/daftar': (context) => const RegisterScreen(),
            '/lupa-sandi': (context) => const ForgotPasswordScreen(),
            '/home': (context) => const HomeShell(),
          },
        );
      },
    );
  }
}
