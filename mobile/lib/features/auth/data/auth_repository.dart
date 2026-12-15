import '../../../core/network/api_client.dart';

class AuthRepository {
  AuthRepository(this._api);

  final ApiClient _api;

  Future<void> requestPasswordLogin({
    required String email,
    required String password,
  }) async {
    await _api.post(
      '/api/customer/password-login',
      body: <String, dynamic>{
        'email': email.trim(),
        'password': password,
      },
    );
  }

  Future<void> requestEmailCode({
    required String email,
    String? name,
  }) async {
    await _api.post(
      '/api/customer/otp/request',
      body: <String, dynamic>{
        'email': email.trim(),
        if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
      },
    );
  }

  Future<Map<String, dynamic>> verifyEmailCode({
    required String email,
    required String code,
    String? name,
  }) {
    return _api.post(
      '/api/customer/otp/verify',
      body: <String, dynamic>{
        'email': email.trim(),
        'code': code.trim(),
        if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
      },
    );
  }
}
