import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class KeyStore {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _key = 'openai_api_key';

  static Future<String?> read() => _storage.read(key: _key);

  static Future<void> save(String apiKey) => _storage.write(key: _key, value: apiKey.trim());

  static Future<void> clear() => _storage.delete(key: _key);
}
