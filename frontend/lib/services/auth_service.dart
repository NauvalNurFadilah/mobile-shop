import 'package:image_picker/image_picker.dart';
import '../models/user_model.dart';
import 'api_service.dart';

class AuthService {
  final ApiService _api;
  AuthService(this._api);

  Future<Map<String, dynamic>> register({
    required String fullName,
    required String username,
    required String email,
    required String phoneNumber,
    required String password,
    required String confirmPassword,
    String? address,
  }) async {
    final res = await _api.post('/auth/register', data: {
      'full_name': fullName,
      'username': username,
      'email': email,
      'phone_number': phoneNumber,
      'password': password,
      'confirm_password': confirmPassword,
      'address': address,
    });
    return res['data'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) async {
    final res = await _api.post('/auth/login', data: {
      'identifier': identifier,
      'password': password,
    });
    return res['data'] as Map<String, dynamic>;
  }

  Future<void> logout(String? refreshToken) async {
    try {
      await _api.post('/auth/logout', data: {
        if (refreshToken != null) 'refreshToken': refreshToken,
      });
    } catch (_) {}
  }

  Future<UserModel> getMe() async {
    final res = await _api.get('/auth/me');
    return UserModel.fromJson(res['data']['user'] as Map<String, dynamic>);
  }

  Future<String?> forgotPassword(String email) async {
    final res = await _api.post('/auth/forgot-password', data: {'email': email});
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      return data['resetToken']?.toString();
    }
    return null;
  }

  Future<void> resetPassword(String token, String newPassword) async {
    await _api.post('/auth/reset-password', data: {
      'token': token,
      'new_password': newPassword,
    });
  }

  Future<void> verifyEmail(String token) async {
    await _api.post('/auth/verify-email', data: {'token': token});
  }

  Future<UserModel> getProfile() async {
    final res = await _api.get('/profile');
    return UserModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<UserModel> updateProfile({
    String? fullName,
    String? username,
    String? email,
    String? phoneNumber,
    String? bio,
    String? location,
    String? address,
  }) async {
    final res = await _api.put('/profile', data: {
      if (fullName != null) 'full_name': fullName,
      if (username != null) 'username': username,
      if (email != null) 'email': email,
      if (phoneNumber != null) 'phone_number': phoneNumber,
      if (bio != null) 'bio': bio,
      if (location != null) 'location': location,
      if (address != null) 'address': address,
    });
    return UserModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<String?> uploadProfilePhoto(XFile file) async {
    final res = await _api.uploadMultipart('/profile/photo', fileField: 'photo', files: [file]);
    return res['data']?['profile_photo']?.toString();
  }

  Future<void> deleteProfilePhoto() => _api.delete('/profile/photo');

  Future<String?> uploadCoverPhoto(XFile file) async {
    final res = await _api.uploadMultipart('/profile/cover', fileField: 'cover', files: [file]);
    return res['data']?['cover_photo']?.toString();
  }

  Future<void> deleteCoverPhoto() => _api.delete('/profile/cover');

  Future<void> changePassword(String currentPassword, String newPassword) async {
    await _api.put('/profile/password', data: {
      'current_password': currentPassword,
      'new_password': newPassword,
    });
  }

  Future<Map<String, dynamic>> getPublicProfile(String identifier) async {
    final res = await _api.get('/profile/$identifier');
    return res['data'] as Map<String, dynamic>;
  }
}
