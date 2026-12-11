import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Resolves the backend base URL: deployed API first, local server as fallback.
abstract final class ApiConfig {
  static const String _overrideBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _overrideLocalBaseUrl = String.fromEnvironment(
    'LOCAL_API_BASE_URL',
  );

  /// Base URL backend FastAPI Hadirin (sudah di-deploy).
  /// Bisa di-override saat build/run via `--dart-define=API_BASE_URL=...`.
  static const String _defaultBaseUrl = 'https://api.hadirin.link';

  static String _activeBaseUrl = _normalize(
    _overrideBaseUrl.isNotEmpty ? _overrideBaseUrl : _defaultBaseUrl,
  );
  static bool _usingLocalServer = false;

  /// Base URL aktif. Dipakai semua service setelah [resolveBaseUrl] selesai.
  static String get baseUrl => _activeBaseUrl;

  static bool get usingLocalServer => _usingLocalServer;

  static String get remoteBaseUrl => _normalize(
    _overrideBaseUrl.isNotEmpty ? _overrideBaseUrl : _defaultBaseUrl,
  );

  /// Server lokal yang dicoba saat API deployed tidak bisa dihubungi.
  ///
  /// Android memakai `adb reverse tcp:8000 tcp:8000` (HP fisik) atau
  /// `10.0.2.2` (emulator). Desktop dan web memakai localhost.
  static List<String> get localBaseUrls {
    if (_overrideLocalBaseUrl.isNotEmpty) {
      return [_normalize(_overrideLocalBaseUrl)];
    }
    if (kIsWeb) {
      return const ['http://localhost:8000'];
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return const ['http://10.0.2.2:8000', 'http://127.0.0.1:8000'];
      default:
        return const ['http://127.0.0.1:8000', 'http://localhost:8000'];
    }
  }

  /// Pilih API deployed bila hidup, selain itu server lokal yang hidup.
  ///
  /// API deployed dicek lebih dulu supaya startup normal tidak menunggu
  /// timeout server lokal. Server lokal dicek paralel hanya saat API mati.
  /// Bila tidak ada yang hidup, base URL tetap ke API deployed supaya pesan
  /// error menyebut server yang seharusnya dipakai.
  static Future<void> resolveBaseUrl({
    Future<bool> Function(Uri uri)? probe,
  }) async {
    final check = probe ?? _probe;

    if (await check(Uri.parse('$remoteBaseUrl/'))) {
      _activeBaseUrl = remoteBaseUrl;
      _usingLocalServer = false;
      debugPrint('Hadirin API: $_activeBaseUrl');
      return;
    }

    final locals = [
      for (final local in localBaseUrls)
        if (local != remoteBaseUrl) local,
    ];
    final reachable = await Future.wait(
      locals.map((base) => check(Uri.parse('$base/'))),
    );

    for (var i = 0; i < locals.length; i++) {
      if (!reachable[i]) continue;
      _activeBaseUrl = locals[i];
      _usingLocalServer = true;
      debugPrint('Hadirin API: $_activeBaseUrl');
      return;
    }

    _activeBaseUrl = remoteBaseUrl;
    _usingLocalServer = false;
    debugPrint('Hadirin API: $remoteBaseUrl (server lokal tidak aktif)');
  }

  static Future<bool> _probe(Uri uri) async {
    final client = http.Client();
    try {
      final response = await client
          .get(uri)
          .timeout(const Duration(milliseconds: 1500));
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    } finally {
      client.close();
    }
  }

  static String _normalize(String baseUrl) {
    final trimmed = baseUrl.trim();
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  @visibleForTesting
  static void resetForTest() {
    _activeBaseUrl = _normalize(
      _overrideBaseUrl.isNotEmpty ? _overrideBaseUrl : _defaultBaseUrl,
    );
    _usingLocalServer = false;
  }
}
