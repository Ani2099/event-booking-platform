import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.model.dart';
import 'api_service.dart';

class AuthProvider extends ChangeNotifier {
  UserModel? _user;
  String? _token;
  bool _isLoading = false;
  bool _rememberMe = true;

  UserModel? get user => _user;
  String? get token => _token;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _token != null;
  bool get rememberMe => _rememberMe;

  final LocalAuthentication _localAuth = LocalAuthentication();

  AuthProvider() {
    _initSettings();
    _tryAutoLogin();
  }

  Future<void> _initSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _rememberMe = prefs.getBool('remember_me') ?? true;
  }

  Future<void> setRememberMe(bool value) async {
    _rememberMe = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('remember_me', value);
    notifyListeners();
  }

  Future<void> _tryAutoLogin() async {
    _isLoading = true;
    notifyListeners();

    try {
      final token = await ApiService.getToken();
      if (token != null && _rememberMe) {
        _token = token;
        _user = await ApiService.getProfile();
      }
    } catch (e) {
      debugPrint('Auto-login failed (session expired): $e');
      await ApiService.clearTokens();
      _token = null;
      _user = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final data = await ApiService.login(email, password);
      _token = data['token'];
      _user = UserModel.fromJson(data['user']);
      
      // Store credentials for biometric auto-login verification
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('saved_email', email);
      
      if (_rememberMe) {
        await ApiService.saveCredentials(email, password);
      } else {
        await ApiService.clearCredentials();
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signup(String name, String email, String password, String role) async {
    _isLoading = true;
    notifyListeners();

    try {
      final data = await ApiService.signup(name, email, password, role);
      _token = data['token'];
      _user = UserModel.fromJson(data['user']);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('saved_email', email);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Biometric Login flow
  Future<bool> authenticateBiometrically() async {
    try {
      final bool canAuthenticateWithBiometrics = await _localAuth.canCheckBiometrics;
      final bool isDeviceSupported = await _localAuth.isDeviceSupported();
      
      if (!canAuthenticateWithBiometrics && !isDeviceSupported) {
        debugPrint('[Biometrics] Device does not support biometrics.');
        return false;
      }

      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Please authenticate to log into EpicPass',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );

      if (didAuthenticate) {
        final savedToken = await ApiService.getToken();
        if (savedToken != null) {
          _token = savedToken;
          _isLoading = true;
          notifyListeners();
          
          try {
            _user = await ApiService.getProfile();
            _isLoading = false;
            notifyListeners();
            return true;
          } catch (e) {
            _token = null;
            _isLoading = false;
            notifyListeners();
            return false;
          }
        }
      }
      return false;
    } catch (e) {
      debugPrint('[Biometrics] Error during biometric check: $e');
      return false;
    }
  }

  Future<void> refreshProfile() async {
    if (!isAuthenticated) return;
    try {
      _user = await ApiService.getProfile();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> logout() async {
    _token = null;
    _user = null;
    await ApiService.clearTokens();
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('saved_email');
    notifyListeners();
  }
}
