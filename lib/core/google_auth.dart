import 'package:google_sign_in/google_sign_in.dart';

/// Helper login Google (Firebase Auth / Google Sign-In).
///
/// Mobile minta ID token lalu kirim ke backend `POST /auth/google` untuk
/// diverifikasi dan dipetakan ke akun Livora. Server pakai
/// `GOOGLE_CLIENT_ID` (Web Client ID) untuk memvalidasi klaim `aud`.
class GoogleAuthService {
  GoogleAuthService._();

  /// Web Client ID dari Firebase console. Bisa diganti lewat
  /// --dart-define=GOOGLE_CLIENT_ID=... bila enable buat project baru.
  static const String clientId = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
    defaultValue: '573438691498-4du7d2vk7503qc5k8r2ud698ed933s48.apps.googleusercontent.com',
  );

  static bool get siap => clientId.isNotEmpty;

  static GoogleSignIn? _instance;

  static GoogleSignIn get _gsi => _instance ??= GoogleSignIn(
    serverClientId: siap ? clientId : null,
    scopes: const ['email', 'profile'],
  );

  /// Minta user pilih akun Google ke kembalikan ID token, atau null kalau
  /// batal. Melempar [Exception] bila konfigurasi belum ada / gagal.
  static Future<String?> ambilIdToken() async {
    if (!siap) {
      throw Exception(
        'Login Google belum dikonfigurasi. Terapkan firebase config dulu '
        '(google-services.json + GOOGLE_CLIENT_ID).',
      );
    }

    final akun = await _gsi.signIn();

    if (akun == null) return null; // user batal pilih akun.

    final otentikasi = await akun.authentication;
    final token = otentikasi.idToken;

    if (token == null || token.isEmpty) {
      throw Exception('Google tidak mengirim ID token. Coba lagi.');
    }

    return token;
  }

  /// Keluar dari pilihan akun Google (dipanggil saat logout akun Livora).
  static Future<void> keluar() async {
    if (!siap) return;
    await _gsi.disconnect();
  }
}
