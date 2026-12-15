import 'package:flutter/foundation.dart';
import '../core/dio_client.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service, this._storage)
      : _user = _storage.token == null ? null : _storage.user;

  final AuthService _service;
  final StorageService _storage;

  UserModel? _user;
  OtpRequest? _otpRequest;
  String _countryCode = '';
  String _phone = '';
  bool _loading = false;
  String? _error;

  UserModel? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get loading => _loading;
  String? get error => _error;
  String? get debugOtp => _otpRequest?.debugOtp;
  String get maskedTarget => '$_countryCode $_phone';

  Future<bool> sendOtp(String countryCode, String phone) => _run(() async {
        _otpRequest = await _service.sendOtp(countryCode, phone);
        _countryCode = countryCode;
        _phone = phone;
      });

  Future<bool> resendOtp() => sendOtp(_countryCode, _phone);

  Future<bool> verifyOtp(String otp) => _run(() async {
        final request = _otpRequest;
        if (request == null) throw ApiException('Request a new OTP.');
        final result = await _service.verifyOtp(request.poeId, otp);
        await _storage.saveSession(result.token, result.user);
        _user = result.user;
        _otpRequest = null;
      });

  /// Reloads the profile from /me and caches it. Returns an error message,
  /// or null on success. Does not touch the login loading/error state.
  Future<String?> refreshProfile() async {
    if (_user == null) return null;
    try {
      final fresh = await _service.me();
      if (_user == null) return null; // logged out while waiting
      final token = _storage.token;
      if (token != null) await _storage.saveSession(token, fresh);
      _user = fresh;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e, s) {
      debugPrint('Profile error: $e\n$s');
      return 'Could not refresh your profile.';
    }
  }

  Future<void> logout() async {
    await _storage.clear();
    _user = null;
    _otpRequest = null;
    _error = null;
    notifyListeners();
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (_loading) return false;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
    } catch (e, s) {
      debugPrint('Auth error: $e\n$s');
      _error = 'Something went wrong. Try again.';
    } finally {
      _loading = false;
      notifyListeners();
    }
    return false;
  }
}