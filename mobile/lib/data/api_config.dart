abstract final class ApiConfig {
  static const String _overrideBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Base URL backend FastAPI Hadirin (sudah di-deploy).
  /// Bisa di-override saat build/run via `--dart-define=API_BASE_URL=...`.
  static const String _defaultBaseUrl = 'https://api.hadirin.link';

  static String get baseUrl {
    if (_overrideBaseUrl.isNotEmpty) {
      return _overrideBaseUrl.endsWith('/')
          ? _overrideBaseUrl.substring(0, _overrideBaseUrl.length - 1)
          : _overrideBaseUrl;
    }
    return _defaultBaseUrl;
  }
}
