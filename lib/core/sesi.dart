import 'package:flutter/material.dart';

import 'api_client.dart';
import 'notifikasi.dart';

/// Paksa keluar saat sesi tidak lagi valid (401 dari server).
Future<void> paksaLogout(BuildContext context) async {
  await lepasNotifikasi();
  await ApiClient.setToken(null);
  if (!context.mounted) return;
  Navigator.of(
    context,
    rootNavigator: true,
  ).pushNamedAndRemoveUntil('/login', (route) => false);
}
