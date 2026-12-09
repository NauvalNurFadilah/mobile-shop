import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/storage/storage_service.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final StorageService storage;
  final ApiService apiService;
  late final AuthService _authService;

  UserModel? _user;
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _error;

  AuthProvider({required this.storage, required this.apiService}) {
    _authService = AuthService(apiService);
  }

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  bool get isAuthenticated => _user != null;
  bool get isAdmin => _user?.isAdmin ?? false;
  bool get isSuperAdmin => _user?.isSuperAdmin ?? false;
  String? get error => _error;
  AuthService get authService => _authService;

  Future<void> initSession() async {
    if (_isInitialized) return;
    _isLoading = true;
    notifyListeners();
    try {
      await storage.init();
      final token = await storage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        _user = await _authService.getMe();
      }
    } catch (_) {
      await storage.clearTokens();
      _user = null;
    } finally {
      _isLoading = false;
      _isInitialized = true;
      notifyListeners();
    }
  }

  Future<bool> login(String identifier, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _authService.login(identifier: identifier, password: password);
      await storage.saveTokens(
        data['accessToken'].toString(),
        data['refreshToken'].toString(),
      );
      _user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String username,
    required String email,
    required String phoneNumber,
    required String password,
    required String confirmPassword,
    String? address,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _authService.register(
        fullName: fullName,
        username: username,
        email: email,
        phoneNumber: phoneNumber,
        password: password,
        confirmPassword: confirmPassword,
        address: address,
      );
      await storage.saveTokens(
        data['accessToken'].toString(),
        data['refreshToken'].toString(),
      );
      _user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> refreshProfile() async {
    try {
      _user = await _authService.getProfile();
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> updateProfile({
    String? fullName,
    String? username,
    String? email,
    String? phoneNumber,
    String? bio,
    String? location,
    String? address,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _user = await _authService.updateProfile(
        fullName: fullName,
        username: username,
        email: email,
        phoneNumber: phoneNumber,
        bio: bio,
        location: location,
        address: address,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> uploadProfilePhoto(XFile file) async {
    try {
      await _authService.uploadProfilePhoto(file);
      await refreshProfile();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteProfilePhoto() async {
    try {
      await _authService.deleteProfilePhoto();
      await refreshProfile();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> uploadCoverPhoto(XFile file) async {
    try {
      await _authService.uploadCoverPhoto(file);
      await refreshProfile();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteCoverPhoto() async {
    try {
      await _authService.deleteCoverPhoto();
      await refreshProfile();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    final refreshToken = await storage.getRefreshToken();
    await _authService.logout(refreshToken);
    await storage.clearTokens();
    _user = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
