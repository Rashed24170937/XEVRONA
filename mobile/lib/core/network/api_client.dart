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
  ApiClient({
    http.Client? client,
    FlutterSecureStorage? storage,
  })  : _client = client ?? http.Client(),
        _storage = storage ?? const FlutterSecureStorage();

  static const _cookieKey = 'xevrona_customer_cookies';
  final http.Client _client;
  final FlutterSecureStorage _storage;

  Uri _uri(String path) {
    final base = Uri.parse(AppConfig.apiBaseUrl);
    return base.resolve(path.startsWith('/') ? path.substring(1) : path);
  }

  Future<Map<String, dynamic>> get(String path) async {
    final response = await _client.get(
      _uri(path),
      headers: await _headers(),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final response = await _client.post(
      _uri(path),
      headers: await _headers(),
      body: jsonEncode(body ?? <String, dynamic>{}),
    );
    return _decode(response);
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
      decoded = response.body.isEmpty ? <String, dynamic>{} : jsonDecode(response.body);
    } on FormatException {
      throw ApiException('The server returned an unreadable response.',
          statusCode: response.statusCode);
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map<String, dynamic>
          ? decoded['error']?.toString() ?? 'Request failed.'
          : 'Request failed.';
      throw ApiException(message, statusCode: response.statusCode);
    }

    if (decoded is Map<String, dynamic>) return decoded;
    throw ApiException('Unexpected response format.',
        statusCode: response.statusCode);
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

    // Keep only the app's own short-lived challenge and customer session cookies.
    final cookiePattern = RegExp(r'(?:^|,\\s*)(xv_customer(?:_2fa)?)=([^;,\\s]+)');
    for (final match in cookiePattern.allMatches(header)) {
      final name = match.group(1)!;
      final value = match.group(2)!;
      if (value.isEmpty) {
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
        value: current.entries.map((entry) => '${entry.key}=${entry.value}').join('; '),
      );
    }
  }

  Future<void> clearSession() => _storage.delete(key: _cookieKey);

  void close() => _client.close();
}
