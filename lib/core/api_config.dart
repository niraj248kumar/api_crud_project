import 'package:flutter/foundation.dart';

/// Base URL from lib/asstes/api.json is http://localhost:5000.
///
/// A phone can't use "localhost" (that is the phone itself) — it must use the
/// PC's Wi-Fi IP. Find it with `ipconfig` (IPv4 Address) and update [_lanUrl]
/// if it changes, or override without editing code:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.10:5000
class ApiConfig {
  static const _override = String.fromEnvironment('API_BASE_URL');
  static const _lanUrl = 'http://192.168.1.10:5000';

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      // Works on a real phone (same Wi-Fi) and on the emulator.
      return _lanUrl;
    }
    return 'http://localhost:5000';
  }

  static const status = '/';
  static const register = '/api/users/register';
  static const login = '/api/users/login';
  static const profile = '/api/users/profile';
  static const users = '/api/users';
  static String user(String id) => '/api/users/$id';
}
