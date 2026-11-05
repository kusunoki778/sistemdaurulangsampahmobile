import 'package:flutter/material.dart';

import 'core/api_client.dart';
import 'core/theme.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final sudahLogin = await ApiClient.punyaSesi();
  runApp(LivoraApp(sudahLogin: sudahLogin));
}

class LivoraApp extends StatelessWidget {
  const LivoraApp({super.key, required this.sudahLogin});

  final bool sudahLogin;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Livora',
      debugShowCheckedModeBanner: false,
      theme: LivoraTheme.light,
      initialRoute: sudahLogin ? '/home' : '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/daftar': (context) => const RegisterScreen(),
        '/lupa-sandi': (context) => const ForgotPasswordScreen(),
        '/home': (context) => const HomeShell(),
      },
    );
  }
}
