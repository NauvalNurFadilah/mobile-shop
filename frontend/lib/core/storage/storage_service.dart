import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_constants.dart';

class StorageService {
  static const _accessTokenKey = 'cinax_access_token';
  static const _refreshTokenKey = 'cinax_refresh_token';
  static const _apiUrlKey = 'cinax_api_base_url';
  static const _onboardingKey = 'cinax_onboarding_done';
  static const _themeDarkKey = 'cinax_dark_mode';

  final FlutterSecureStorage _secure = const FlutterSecureStorage();
  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  Future<void> saveTokens(String accessToken, String refreshToken) async {
    await _secure.write(key: _accessTokenKey, value: accessToken);
    await _secure.write(key: _refreshTokenKey, value: refreshToken);
  }

  Future<String?> getAccessToken() => _secure.read(key: _accessTokenKey);
  Future<String?> getRefreshToken() => _secure.read(key: _refreshTokenKey);

  Future<void> clearTokens() async {
    await _secure.delete(key: _accessTokenKey);
    await _secure.delete(key: _refreshTokenKey);
  }

  String getApiBaseUrl() {
    final custom = _prefs?.getString(_apiUrlKey);
    if (custom != null && custom.isNotEmpty) return custom;
    return ApiConstants.defaultBaseUrl;
  }

  Future<void> setApiBaseUrl(String url) async {
    await init();
    await _prefs!.setString(_apiUrlKey, url.trim());
  }

  bool isOnboardingDone() => _prefs?.getBool(_onboardingKey) ?? false;

  Future<void> setOnboardingDone(bool done) async {
    await init();
    await _prefs!.setBool(_onboardingKey, done);
  }

  bool isDarkMode() => _prefs?.getBool(_themeDarkKey) ?? false;

  Future<void> setDarkMode(bool dark) async {
    await init();
    await _prefs!.setBool(_themeDarkKey, dark);
  }
}
