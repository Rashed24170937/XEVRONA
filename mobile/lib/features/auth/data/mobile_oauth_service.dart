import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:app_links/app_links.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import 'auth_repository.dart';

class MobileOAuthService {
  MobileOAuthService(this._repository);

  final AuthRepository _repository;
  final AppLinks _appLinks = AppLinks();
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const _stateKey = 'mobile_oauth_pending_state';
  static const _verifierKey = 'mobile_oauth_pending_verifier';

  Stream<Uri> get uriLinkStream => _appLinks.uriLinkStream;

  Future<Uri?> getInitialLink() => _appLinks.getInitialLink();

  String _randomToken() {
    final bytes = List<int>.generate(32, (_) => Random.secure().nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  Future<void> start(String provider) async {
    if (provider != 'google' && provider != 'facebook') {
      throw const ApiException('Unsupported sign-in provider.');
    }
    final verifier = _randomToken();
    final challenge = base64Url
        .encode(sha256.convert(utf8.encode(verifier)).bytes)
        .replaceAll('=', '');
    final state = _randomToken();
    await _storage.write(key: _stateKey, value: state);
    await _storage.write(key: _verifierKey, value: verifier);

    final uri = Uri.parse(AppConfig.apiBaseUrl)
        .resolve('/api/customer/oauth/start/$provider')
        .replace(queryParameters: {
      'mobile': '1',
      'app_state': state,
      'code_challenge': challenge,
    });
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      await _clearPending();
      throw const ApiException('Could not open the sign-in provider.');
    }
  }

  Future<Map<String, dynamic>?> complete(Uri uri) async {
    if (uri.scheme != 'xevrona' ||
        uri.host != 'oauth' ||
        uri.path != '/callback') {
      return null;
    }
    final ticket = uri.queryParameters['ticket'];
    final returnedState = uri.queryParameters['state'];
    final expectedState = await _storage.read(key: _stateKey);
    final verifier = await _storage.read(key: _verifierKey);
    if (returnedState == null ||
        expectedState == null ||
        verifier == null ||
        expectedState != returnedState) {
      await _clearPending();
      throw const ApiException(
          'Sign-in state did not match. Please try again.');
    }

    final callbackError = uri.queryParameters['error'];
    if (callbackError != null) {
      await _clearPending();
      final message = switch (callbackError) {
        'provider-not-configured' =>
          'This sign-in provider is not configured yet.',
        'oauth-cancelled' => 'Sign-in was cancelled.',
        'account-link-required' =>
          'This email already has an account. Sign in with email first to link it.',
        'email-unverified' => 'The provider email address is not verified.',
        'facebook-email-required' =>
          'Facebook did not provide an email address for this account.',
        'too-many-codes' =>
          'Too many verification codes were sent. Please try again later.',
        'verification-email-failed' =>
          'Could not send the verification email. Please try again.',
        _ => 'Provider sign-in failed. Please try again.',
      };
      throw ApiException(message);
    }
    if (ticket == null) {
      await _clearPending();
      throw const ApiException('The sign-in callback is incomplete.');
    }

    final result = await _repository.redeemMobileOAuth(
      ticket: ticket,
      verifier: verifier,
      state: returnedState,
    );
    await _clearPending();
    return result;
  }

  Future<void> _clearPending() async {
    await _storage.delete(key: _stateKey);
    await _storage.delete(key: _verifierKey);
  }
}
