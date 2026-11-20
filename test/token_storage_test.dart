import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livora_mobile/core/api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await ApiClient.setToken(null);
  });

  test('token baru hanya disimpan di secure storage', () async {
    await ApiClient.setToken('token-baru');

    const secure = FlutterSecureStorage();
    expect(await secure.read(key: 'livora_token'), 'token-baru');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('livora_token'), isNull);
  });

  test('token lama di SharedPreferences dimigrasikan lalu dibersihkan', () async {
    SharedPreferences.setMockInitialValues({'livora_token': 'token-lama'});

    expect(await ApiClient.getToken(), 'token-lama');

    const secure = FlutterSecureStorage();
    expect(await secure.read(key: 'livora_token'), 'token-lama');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('livora_token'), isNull);
  });

  test('logout menghapus token dari secure storage', () async {
    await ApiClient.setToken('token-hapus');
    await ApiClient.setToken(null);

    const secure = FlutterSecureStorage();
    expect(await secure.read(key: 'livora_token'), isNull);
    expect(await ApiClient.punyaSesi(), isFalse);
  });
}
