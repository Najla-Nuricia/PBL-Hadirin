import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/api_config.dart';

void main() {
  setUp(ApiConfig.resetForTest);
  tearDown(ApiConfig.resetForTest);

  test('uses the deployed API when it is reachable', () async {
    await ApiConfig.resolveBaseUrl(
      probe: (uri) async => uri.host == Uri.parse(ApiConfig.remoteBaseUrl).host,
    );

    expect(ApiConfig.baseUrl, ApiConfig.remoteBaseUrl);
    expect(ApiConfig.usingLocalServer, isFalse);
  });

  test('falls back to the first reachable local server', () async {
    final local = ApiConfig.localBaseUrls.first;

    await ApiConfig.resolveBaseUrl(
      probe: (uri) async => uri.host == Uri.parse(local).host,
    );

    expect(ApiConfig.baseUrl, local);
    expect(ApiConfig.usingLocalServer, isTrue);
  });

  test('keeps the deployed API when nothing is reachable', () async {
    await ApiConfig.resolveBaseUrl(probe: (_) async => false);

    expect(ApiConfig.baseUrl, ApiConfig.remoteBaseUrl);
    expect(ApiConfig.usingLocalServer, isFalse);
  });
}
