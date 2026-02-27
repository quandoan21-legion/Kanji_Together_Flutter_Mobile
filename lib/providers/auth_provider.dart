// This provider owns authentication state for the app.

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../models/auth_tokens.dart';
import '../models/auth_user.dart';
import '../services/auth_api_service.dart';
import '../services/device_api_service.dart';
import '../services/secure_token_storage.dart';
import '../services/user_api_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    AuthApiService? apiService,
    DeviceApiService? deviceApiService,
    SecureTokenStorage? storage,
    UserApiService? userApiService,
  })  : _apiService = apiService ?? AuthApiService(),
        _deviceApiService = deviceApiService ?? DeviceApiService(),
        _storage = storage ?? SecureTokenStorage(),
        _userApiService = userApiService ?? UserApiService();

  final AuthApiService _apiService;
  final DeviceApiService _deviceApiService;
  final SecureTokenStorage _storage;
  final UserApiService _userApiService;

  AuthUser? _user;
  AuthTokens? _tokens;
  bool _isLoading = false;
  bool _isInitializing = false;
  String? _errorMessage;

  AuthUser? get user => _user;
  AuthTokens? get tokens => _tokens;
  bool get isLoading => _isLoading;
  bool get isInitializing => _isInitializing;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _tokens != null;

  Future<void> loadFromStorage() async {
    _setInitializing(true);
    try {
      _tokens = await _storage.readTokens();
      _user = await _storage.readUser();

      if (_tokens != null) {
        await _refreshAccessToken();
      }

      _errorMessage = null;
    } on Exception catch (error) {
      await _storage.clearAll();
      _user = null;
      _tokens = null;
      _errorMessage = error.toString();
    } finally {
      _setInitializing(false);
    }
  }

  Future<void> register({
    required String name,
    required String username,
    required String displayName,
    required String avatarUrl,
    required String phoneNumber,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      final result = await _apiService.register(
        name: name,
        username: username,
        displayName: displayName,
        avatarUrl: avatarUrl,
        phoneNumber: phoneNumber,
        email: email,
        password: password,
      );

      _user = result.$1;
      _tokens = result.$2;
      await _storage.saveUser(_user!);
      await _storage.saveTokens(_tokens!);
      await registerDeviceToken();
      _errorMessage = null;
    } on Exception catch (error) {
      _errorMessage = error.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      final result = await _apiService.login(
        email: email,
        password: password,
      );
      _user = result.$1;
      _tokens = result.$2;
      await _storage.saveUser(_user!);
      await _storage.saveTokens(_tokens!);
      await registerDeviceToken();
      _errorMessage = null;
    } on Exception catch (error) {
      _errorMessage = error.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> refresh() async {
    _setLoading(true);
    try {
      await _refreshAccessToken();
      await registerDeviceToken();
      _errorMessage = null;
    } on Exception catch (error) {
      await _storage.clearAll();
      _user = null;
      _tokens = null;
      _errorMessage = error.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    _setLoading(true);
    try {
      await _apiService.logout(accessToken: _tokens?.accessToken);
    } on Exception {
      // Best-effort only; tokens are stateless.
    } finally {
      await _storage.clearAll();
      _user = null;
      _tokens = null;
      _errorMessage = null;
      _setLoading(false);
    }
  }

  Future<void> registerDeviceToken({
    String? deviceId,
    String? appVersion,
  }) async {
    final accessToken = _tokens?.accessToken;
    if (accessToken == null) {
      debugPrint('Device token sync skipped: missing access token.');
      return;
    }

    final fcmToken = await FirebaseMessaging.instance.getToken();
    if (fcmToken == null || fcmToken.isEmpty) {
      debugPrint('Device token sync skipped: missing FCM token.');
      return;
    }

    try {
      debugPrint('Registering device token: $fcmToken');
      await _deviceApiService.registerDeviceToken(
        accessToken: accessToken,
        fcmToken: fcmToken,
        platform: _devicePlatform(),
        deviceId: deviceId,
        appVersion: appVersion,
      );
      debugPrint('Device token registered successfully.');
    } catch (_) {
      // Best-effort only; registration can retry later.
      debugPrint('Device token registration failed.');
    }
  }

  String _devicePlatform() {
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return "IOS";
      case TargetPlatform.android:
        return "ANDROID";
      case TargetPlatform.fuchsia:
        return "ANDROID";
      case TargetPlatform.linux:
        return "ANDROID";
      case TargetPlatform.macOS:
        return "IOS";
      case TargetPlatform.windows:
        return "ANDROID";
    }
  }

  Future<void> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {
    _setLoading(true);
    try {
      await _apiService.changePassword(
        email: email,
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      _errorMessage = null;
    } on Exception catch (error) {
      _errorMessage = error.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> requestOtp({required String email}) async {
    _setLoading(true);
    try {
      await _apiService.requestOtp(email: email);
      _errorMessage = null;
    } on Exception catch (error) {
      _errorMessage = error.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> verifyOtp({
    required String email,
    required String otpCode,
  }) async {
    _setLoading(true);
    try {
      await _apiService.verifyOtp(email: email, otpCode: otpCode);
      _errorMessage = null;
    } on Exception catch (error) {
      _errorMessage = error.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateUserInfo({
    String? name,
    String? username,
    String? displayName,
    String? avatarUrl,
    String? phoneNumber,
    String? email,
    bool? isVerified,
  }) async {
    final data = <String, dynamic>{};
    if (name != null) data['name'] = name;
    if (username != null) data['username'] = username;
    if (displayName != null) data['display_name'] = displayName;
    if (avatarUrl != null) data['avatar_url'] = avatarUrl;
    if (phoneNumber != null) data['phone_number'] = phoneNumber;
    if (email != null) data['email'] = email;
    if (isVerified != null) data['is_verified'] = isVerified;

    if (data.isEmpty) {
      return;
    }

    await _updateUserData(data);
  }

  Future<void> updateAvatarUrl(String avatarUrl) async {
    await _updateUserData(<String, dynamic>{
      'avatar_url': avatarUrl,
    });
  }

  Future<void> _updateUserData(Map<String, dynamic> data) async {
    final currentUser = _user;
    if (currentUser?.id == null) {
      throw Exception('Thiếu ID người dùng.');
    }
    if (_tokens?.accessToken == null) {
      throw Exception('Thiếu access token.');
    }

    _setLoading(true);
    try {
      final updatedUser = await _runWithRefresh(
        (token) => _userApiService.updateUser(
          id: currentUser!.id!,
          data: data,
          accessToken: token,
        ),
      );
      _user = updatedUser;
      await _storage.saveUser(updatedUser);
      _errorMessage = null;
    } on Exception catch (error) {
      _errorMessage = error.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _refreshAccessToken() async {
    final refreshToken = _tokens?.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) {
      return;
    }

    final accessToken = await _apiService.refreshAccessToken(refreshToken);
    _tokens = _tokens?.copyWith(accessToken: accessToken);
    if (_tokens != null) {
      await _storage.saveTokens(_tokens!);
    }
  }

  Future<T> _runWithRefresh<T>(
    Future<T> Function(String accessToken) action,
  ) async {
    final accessToken = _tokens?.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Thiếu access token.');
    }

    try {
      return await action(accessToken);
    } on UserApiUnauthorized {
      try {
        await _refreshAccessToken();
      } on Exception {
        await logout();
        rethrow;
      }

      final refreshedAccessToken = _tokens?.accessToken;
      if (refreshedAccessToken == null || refreshedAccessToken.isEmpty) {
        await logout();
        throw Exception('Unable to refresh access token.');
      }

      try {
        return await action(refreshedAccessToken);
      } on UserApiUnauthorized {
        await logout();
        rethrow;
      }
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setInitializing(bool value) {
    _isInitializing = value;
    notifyListeners();
  }
}
