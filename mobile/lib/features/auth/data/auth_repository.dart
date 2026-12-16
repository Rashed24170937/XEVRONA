import '../../../core/network/api_client.dart';

class AuthRepository {
  AuthRepository(this._api);

  final ApiClient _api;

  Future<Map<String, dynamic>> redeemMobileOAuth({
    required String ticket,
    required String verifier,
    required String state,
  }) {
    return _api.post(
      '/api/customer/oauth/redeem',
      body: <String, dynamic>{
        'ticket': ticket,
        'verifier': verifier,
        'state': state,
      },
    );
  }

  Future<void> requestPasswordLogin({
    required String email,
    required String password,
  }) async {
    await _api.post(
      '/api/customer/password-login',
      body: <String, dynamic>{'email': email.trim(), 'password': password},
    );
  }

  Future<void> requestEmailCode({required String email, String? name}) async {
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

  Future<void> requestStaffLogin({
    required String email,
    required String password,
    required String portal,
  }) async {
    final path =
        portal == 'super' ? '/api/auth/super-login' : '/api/auth/request';
    await _api.post(
      path,
      body: <String, dynamic>{
        'email': email.trim(),
        'password': password,
        if (portal == 'admin') 'portal': 'admin',
      },
    );
  }

  Future<Map<String, dynamic>> verifyStaffCode({
    required String email,
    required String code,
    required String portal,
  }) {
    return _api.post(
      '/api/auth/verify',
      body: <String, dynamic>{
        'email': email.trim(),
        'code': code.trim(),
        'portal': portal,
      },
    );
  }
}
