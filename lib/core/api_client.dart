import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Galat dari API Livora: membawa status code, pesan, dan errors per field.
class ApiException implements Exception {
  ApiException(this.statusCode, this.message, {this.errors});

  final int statusCode;
  final String message;
  final Map<String, dynamic>? errors;

  bool get isAuthError => statusCode == 401;

  /// Pesan validasi pertama (untuk snackbar/banner).
  String get errorPertama {
    final errs = errors;
    if (errs == null || errs.isEmpty) return message;
    final nilaiPertama = errs.values.first;
    if (nilaiPertama is List && nilaiPertama.isNotEmpty) {
      return nilaiPertama.first.toString();
    }
    return nilaiPertama.toString();
  }

  /// Pesan error untuk satu field form (mis. "email").
  String? errorField(String field) {
    final nilai = errors?[field];
    if (nilai is List && nilai.isNotEmpty) return nilai.first.toString();
    if (nilai is String) return nilai;
    return null;
  }

  @override
  String toString() => message;
}

/// Klien API Livora.
/// Semua respons backend berbentuk envelope {status, message?, data, errors?};
/// metode di sini mengembalikan body JSON penuh.
class ApiClient {
  ApiClient._();

  /// Ganti lewat --dart-define=LIVORA_API=... kalau perlu arahkan ke lokal.
  static const String baseUrl = String.fromEnvironment(
    'LIVORA_API',
    defaultValue: 'https://livora-backend-txpl.onrender.com/api',
  );

  static const String _tokenKey = 'livora_token';

  // Render free punya cold start ~50-60 detik, jadi timeout longgar.
  static const Duration _timeout = Duration(seconds: 90);

  static String? _tokenCache;

  static Future<String?> getToken() async {
    if (_tokenCache != null) return _tokenCache;
    final prefs = await SharedPreferences.getInstance();
    _tokenCache = prefs.getString(_tokenKey);
    return _tokenCache;
  }

  static Future<void> setToken(String? token) async {
    _tokenCache = (token == null || token.isEmpty) ? null : token;
    final prefs = await SharedPreferences.getInstance();
    if (_tokenCache == null) {
      await prefs.remove(_tokenKey);
    } else {
      await prefs.setString(_tokenKey, _tokenCache!);
    }
  }

  static Future<bool> punyaSesi() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  static Future<dynamic> get(
    String path, {
    Map<String, String>? query,
  }) =>
      _kirim('GET', path, query: query);

  static Future<dynamic> post(String path, {Map<String, dynamic>? body}) =>
      _kirim('POST', path, body: body);

  static Future<dynamic> put(String path, {Map<String, dynamic>? body}) =>
      _kirim('PUT', path, body: body);

  static Future<dynamic> delete(String path) => _kirim('DELETE', path);

  static Future<dynamic> _kirim(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final token = await getToken();

    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    http.Response response;
    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      response = await http.Response.fromStream(
        await request.send().timeout(_timeout),
      );
    } on TimeoutException {
      throw ApiException(
        0,
        'Server tidak merespons. Coba lagi beberapa saat (server mungkin sedang cold start).',
      );
    } catch (_) {
      throw ApiException(0, 'Tidak dapat terhubung ke server. Periksa koneksi internet.');
    }

    Map<String, dynamic> json;
    try {
      json = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(
        response.statusCode,
        'Respons server tidak valid (${response.statusCode}).',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json;
    }

    throw ApiException(
      response.statusCode,
      (json['message'] as String?) ?? 'Terjadi kesalahan pada server.',
      errors: (json['errors'] as Map<String, dynamic>?) ?? const {},
    );
  }
}
