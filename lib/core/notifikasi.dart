import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';

/// Notifikasi sistem HP (FCM).
///
/// Alur: app minta izin, ambil token perangkat, lalu daftarkan ke backend
/// (`POST /fcm-token`). Backend mengirim notifikasi tiap transaksi berhasil.
/// Saat app di latar belakang, Android menampilkan payload `notification`
/// otomatis. Saat app sedang dibuka, `onMessage` menampilkannya lewat
/// notifikasi lokal supaya tetap muncul di status bar.

const String _kunciToken = 'livora_fcm_token';
const String _kanalId = 'livora_transaksi';
const String _kanalNama = 'Notifikasi Livora';
const String _kanalDeskripsi = 'Kabar setoran, reward, dan pencairan Livora.';

final FlutterLocalNotificationsPlugin _notifLokal =
    FlutterLocalNotificationsPlugin();

bool _fcmSiap = false;
bool _notifLokalSiap = false;
bool _ikutRefresh = false;

/// Handler pesan latar belakang, wajib terdaftar di top-level agar payload
/// tampil di status bar (tampilan diurus OS karena payload `notification`).
@pragma('vm:entry-point')
Future<void> latarBelakangNotif(RemoteMessage pesan) async {
  // Tidak ada kerja tambahan: notifikasi sudah dirender Android.
}

/// Siapkan plugin notifikasi lokal untuk pesan yang masuk saat app dibuka.
Future<void> _siapkanNotifLokal() async {
  if (_notifLokalSiap) return;

  const pengaturan = InitializationSettings(
    android: AndroidInitializationSettings('ic_stat_livora'),
    iOS: DarwinInitializationSettings(),
  );

  await _notifLokal.initialize(
    settings: pengaturan,
    onDidReceiveNotificationResponse: (_) {},
  );

  final android = _notifLokal.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>();

  await android?.createNotificationChannel(
    const AndroidNotificationChannel(
      _kanalId,
      _kanalNama,
      description: _kanalDeskripsi,
      importance: Importance.high,
    ),
  );

  _notifLokalSiap = true;
}

/// Tampilkan pesan FCM yang masuk saat app sedang dibuka.
Future<void> _tampilkanNotifikasi(RemoteMessage pesan) async {
  if (!_notifLokalSiap) return;

  final judul = (pesan.notification?.title ?? '').trim();
  final isi = (pesan.notification?.body ?? '').trim();

  try {
    await _notifLokal.show(
      id: DateTime.now().millisecondsSinceEpoch.remainder(0x7fffffff),
      title: judul.isEmpty ? 'Livora' : judul,
      body: isi.isEmpty ? 'Ada kabar baru dari Livora.' : isi,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _kanalId,
          _kanalNama,
          channelDescription: _kanalDeskripsi,
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_stat_livora',
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  } catch (_) {
    // Gagal menampilkan notifikasi lokal tidak boleh mengganggu app.
  }
}

/// Siapkan SDK Firebase + notifikasi lokal. Idempoten.
Future<void> siapkanFirebase() async {
  if (_fcmSiap) return;

  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(latarBelakangNotif);

  try {
    await _siapkanNotifLokal();
    FirebaseMessaging.onMessage.listen((pesan) {
      _tampilkanNotifikasi(pesan);
    });
  } catch (_) {
    // Plugin notifikasi lokal gagal disiapkan; FCM latar belakang tetap jalan.
  }

  _fcmSiap = true;
}

/// Daftarkan perangkat ini ke backend untuk user yang sedang login.
/// Dipanggil saat HomeShell dibuka (masuk beranda dari mana pun).
Future<void> daftarNotifikasi() async {
  try {
    await siapkanFirebase();

    final fcm = FirebaseMessaging.instance;
    // Android 13+: dialog izin notifikasi; iOS juga lewat sini.
    await fcm.requestPermission();

    final token = await fcm.getToken();

    if (token != null && token.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kunciToken, token);

      await ApiClient.post('/fcm-token', body: {
        'token': token,
        'platform': 'android',
      });
    }

    // Token bisa dirotasi Google, selalu daftar ulang saat berubah.
    if (!_ikutRefresh) {
      _ikutRefresh = true;
      fcm.onTokenRefresh.listen((tokenBaru) async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_kunciToken, tokenBaru);
        try {
          await ApiClient.post('/fcm-token', body: {
            'token': tokenBaru,
            'platform': 'android',
          });
        } catch (e) {
          // Offline, coba lagi saat aplikasi dibuka kembali.
          debugPrint('Livora notifikasi: gagal refresh token - $e');
        }
      });
    }
  } catch (e) {
    // Gagal permission/SDK tidak boleh bikin app gagal dibuka, tapi
    // jejaknya tetap dicatat agar tidak senyap.
    debugPrint('Livora notifikasi: gagal daftar token - $e');
  }
}

/// Lepas perangkat ini dari notifikasi (dipanggil saat logout).
Future<void> lepasNotifikasi() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kunciToken);

    if (token != null && token.isNotEmpty) {
      await prefs.remove(_kunciToken);
      await ApiClient.delete('/fcm-token', body: {'token': token});
    }
  } catch (_) {
    // Logout harus tetap tuntas walau panggilan API gagal.
  }
}
