import '../core/api_constants.dart';
import '../core/dio_client.dart';
import '../models/user_model.dart';

class AuthService {
  AuthService(this._client);
  final DioClient _client;

  Future<OtpRequest> sendOtp(String countryCode, String phone) async {
    final json = await _client.post(ApiConstants.login,
        {'country_code': countryCode, 'phone_no': phone});
    return OtpRequest.fromJson(json);
  }

  Future<({String token, UserModel user})> verifyOtp(
      int poeId, String otp) async {
    final json = await _client.post(ApiConstants.otpVerify,
        {'property_operation_executive_id': poeId, 'otp': otp});
    final token = json['token'];
    final user = json['user'];
    if (token is! String || token.isEmpty || user is! Map) {
      throw ApiException('Login response was incomplete.');
    }
    return (
      token: token,
      user: UserModel.fromJson(Map<String, dynamic>.from(user)),
    );
  }

  /// GET /me - the signed-in executive's current profile.
  Future<UserModel> me() async {
    final json = await _client.get(ApiConstants.me);
    final user = json['user'];
    if (user is! Map) throw ApiException('Profile response was incomplete.');
    return UserModel.fromJson(Map<String, dynamic>.from(user));
  }
}