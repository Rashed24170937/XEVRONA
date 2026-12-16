import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client, FlutterSecureStorage? storage})
      : _client = client ?? http.Client(),
        _storage = storage ?? const FlutterSecureStorage();

  static const _cookieKey = 'xevrona_customer_cookies';
  static const _requestTimeout = Duration(seconds: 20);
  static const _sessionCookies = {'xv_customer', 'xv_customer_2fa', 'xv_staff'};
  final http.Client _client;
  final FlutterSecureStorage _storage;

  Uri _uri(String path) {
    final base = Uri.parse(AppConfig.apiBaseUrl);
    return base.resolve(path.startsWith('/') ? path.substring(1) : path);
  }

  Future<Map<String, dynamic>> get(String path) async {
    final response = await _client
        .get(_uri(path), headers: await _headers())
        .timeout(_requestTimeout);
    return _decode(response);
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final response = await _client
        .post(
          _uri(path),
          headers: await _headers(),
          body: jsonEncode(body ?? <String, dynamic>{}),
        )
        .timeout(_requestTimeout);
    return _decode(response);
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final response = await _client
        .patch(
          _uri(path),
          headers: await _headers(),
          body: jsonEncode(body ?? <String, dynamic>{}),
        )
        .timeout(_requestTimeout);
    return _decode(response);
  }

  Future<Map<String, dynamic>> delete(String path) async {
    final response = await _client
        .delete(_uri(path), headers: await _headers())
        .timeout(_requestTimeout);
    return _decode(response);
  }

  Future<Map<String, dynamic>> uploadFile(
    String path, {
    required String filePath,
    String fieldName = 'photo',
  }) async {
    final request = http.MultipartRequest('POST', _uri(path));
    request.headers.addAll(await _headers());
    request.headers.remove('Content-Type');
    request.files.add(
      await http.MultipartFile.fromPath(fieldName, filePath),
    );
    final streamed = await _client.send(request).timeout(_requestTimeout);
    final response =
        await http.Response.fromStream(streamed).timeout(_requestTimeout);
    return _decode(response);
  }

  Future<void> logout() async {
    try {
      final request = http.Request('POST', _uri('/api/customer/logout'))
        ..followRedirects = false
        ..headers.addAll(await _headers());
      final streamed = await _client.send(request).timeout(_requestTimeout);
      final response =
          await http.Response.fromStream(streamed).timeout(_requestTimeout);
      await _saveCookies(response.headers['set-cookie']);
      if (response.statusCode >= 500) {
        throw ApiException(
          'Could not sign out. Please try again.',
          statusCode: response.statusCode,
        );
      }
    } finally {
      // Always remove the local customer session, including when the device is
      // offline or the server cannot be reached. The UI can safely return to
      // guest mode without leaving a stale cookie in secure storage.
      await clearCustomerSession();
    }
  }

  Future<Map<String, String>> _headers() async {
    final cookies = await _storage.read(key: _cookieKey);
    return <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (cookies != null && cookies.isNotEmpty) 'Cookie': cookies,
    };
  }

  Future<Map<String, dynamic>> _decode(http.Response response) async {
    await _saveCookies(response.headers['set-cookie']);
    final dynamic decoded;
    try {
      decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);
    } on FormatException {
      throw ApiException(
        'The server returned an unreadable response.',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map<String, dynamic>
          ? decoded['error']?.toString() ?? 'Request failed.'
          : 'Request failed.';
      throw ApiException(message, statusCode: response.statusCode);
    }

    if (decoded is Map<String, dynamic>) return decoded;
    throw ApiException(
      'Unexpected response format.',
      statusCode: response.statusCode,
    );
  }

  Future<void> _saveCookies(String? header) async {
    if (header == null || header.isEmpty) return;

    final current = <String, String>{};
    final stored = await _storage.read(key: _cookieKey);
    if (stored != null) {
      for (final part in stored.split(';')) {
        final index = part.indexOf('=');
        if (index > 0) {
          current[part.substring(0, index).trim()] =
              part.substring(index + 1).trim();
        }
      }
    }

    // A combined Set-Cookie header may contain commas inside Expires attributes.
    final cookieParts = header.split(RegExp(r',(?=\s*[A-Za-z0-9_]+=)'));
    for (final part in cookieParts) {
      final pair = part.split(';').first.trim();
      final index = pair.indexOf('=');
      if (index <= 0) continue;

      final name = pair.substring(0, index).trim();
      if (!_sessionCookies.contains(name)) continue;

      final value = pair.substring(index + 1).trim();
      final expired = RegExp(
            r'(?:^|;)\s*max-age=0(?:;|$)',
            caseSensitive: false,
          ).hasMatch(part) ||
          RegExp(
            r'(?:^|;)\s*expires=Thu, 01 Jan 1970',
            caseSensitive: false,
          ).hasMatch(part);

      if (value.isEmpty || expired) {
        current.remove(name);
      } else {
        current[name] = value;
      }
    }

    if (current.isEmpty) {
      await _storage.delete(key: _cookieKey);
    } else {
      await _storage.write(
        key: _cookieKey,
        value: current.entries
            .map((entry) => '${entry.key}=${entry.value}')
            .join('; '),
      );
    }
  }

  Future<void> clearCustomerSession() =>
      _removeCookies({'xv_customer', 'xv_customer_2fa'});

  Future<void> clearStaffSession() => _removeCookies({'xv_staff'});

  Future<void> clearSession() => _storage.delete(key: _cookieKey);

  Future<void> _removeCookies(Set<String> names) async {
    final stored = await _storage.read(key: _cookieKey);
    if (stored == null || stored.isEmpty) return;
    final remaining = <String, String>{};
    for (final part in stored.split(';')) {
      final index = part.indexOf('=');
      if (index <= 0) continue;
      final name = part.substring(0, index).trim();
      if (!names.contains(name) && _sessionCookies.contains(name)) {
        remaining[name] = part.substring(index + 1).trim();
      }
    }
    if (remaining.isEmpty) {
      await _storage.delete(key: _cookieKey);
    } else {
      await _storage.write(
        key: _cookieKey,
        value: remaining.entries
            .map((entry) => '${entry.key}=${entry.value}')
            .join('; '),
      );
    }
  }

  Future<void> logoutStaff({required String portal}) async {
    try {
      final request = http.Request('POST', _uri('/api/auth/logout'))
        ..followRedirects = false
        ..headers.addAll(await _headers())
        ..headers['Content-Type'] = 'application/x-www-form-urlencoded'
        ..body = 'portal=${Uri.encodeQueryComponent(portal)}';
      final streamed = await _client.send(request).timeout(
            const Duration(seconds: 20),
          );
      final response = await http.Response.fromStream(streamed).timeout(
        const Duration(seconds: 20),
      );
      await _saveCookies(response.headers['set-cookie']);
      if (response.statusCode >= 500) {
        throw ApiException(
          'Could not sign out. Please try again.',
          statusCode: response.statusCode,
        );
      }
    } finally {
      // Staff sign-out must work locally even when the network is unavailable.
      await clearStaffSession();
    }
  }

  void close() => _client.close();
}
