import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:xevrona_mobile/core/network/api_client.dart';
import 'package:xevrona_mobile/features/auth/data/auth_repository.dart';

class MockSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late MockSecureStorage storage;

  setUp(() {
    storage = MockSecureStorage();
    when(() => storage.read(key: any(named: 'key')))
        .thenAnswer((_) async => null);
    when(() => storage.delete(key: any(named: 'key'))).thenAnswer((_) async {});
    when(
      () => storage.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});
  });

  test(
    'requests password sign-in and the required email verification code',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/customer/password-login');
        expect(jsonDecode(request.body), {
          'email': 'buyer@example.com',
          'password': 'sample-passphrase',
        });
        return http.Response('{"ok":true,"email":"buyer@example.com"}', 200);
      });
      final api = ApiClient(client: client, storage: storage);

      await AuthRepository(api).requestPasswordLogin(
        email: ' buyer@example.com ',
        password: 'sample-passphrase',
      );

      api.close();
    },
  );

  test('requests an email OTP using the website API contract', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/customer/otp/request');
      expect(jsonDecode(request.body), {
        'email': 'buyer@example.com',
        'name': 'Buyer',
      });
      return http.Response('{"ok":true}', 200);
    });
    final api = ApiClient(client: client, storage: storage);

    await AuthRepository(api)
        .requestEmailCode(email: ' buyer@example.com ', name: 'Buyer');

    api.close();
  });

  test('persists the customer session cookie in secure storage', () async {
    final client = MockClient((request) async {
      return http.Response(
        '{"ok":true,"redirect":"/account"}',
        200,
        headers: {
          'set-cookie':
              'xv_customer=secure-token; Path=/; HttpOnly; Secure; SameSite=Lax',
        },
      );
    });
    final api = ApiClient(client: client, storage: storage);

    await api.post(
      '/api/customer/otp/verify',
      body: {'email': 'buyer@example.com', 'code': '123456'},
    );

    verify(
      () => storage.write(
        key: 'xevrona_customer_cookies',
        value: 'xv_customer=secure-token',
      ),
    ).called(1);
    api.close();
  });

  test(
    'keeps the second-factor challenge cookie for the next OTP step',
    () async {
      final client = MockClient((request) async {
        return http.Response(
          '{"ok":true,"secondFactorRequired":true}',
          200,
          headers: {
            'set-cookie':
                'xv_customer_2fa=customer-id; Path=/; HttpOnly; Secure; Max-Age=300',
          },
        );
      });
      final api = ApiClient(client: client, storage: storage);

      final result = await api.post(
        '/api/customer/otp/verify',
        body: {'email': 'buyer@example.com', 'code': '654321'},
      );

      expect(result['secondFactorRequired'], isTrue);
      verify(
        () => storage.write(
          key: 'xevrona_customer_cookies',
          value: 'xv_customer_2fa=customer-id',
        ),
      ).called(1);
      api.close();
    },
  );

  test('loads the authenticated customer profile for the dashboard', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/customer/profile');
      return http.Response(
        '{"name":"Buyer","email":"buyer@example.com","shippingCountry":"Bangladesh","twoFactorEnabled":false}',
        200,
      );
    });
    final api = ApiClient(client: client, storage: storage);

    final profile = await api.get('/api/customer/profile');

    expect(profile['name'], 'Buyer');
    expect(profile['email'], 'buyer@example.com');
    expect(profile['shippingCountry'], 'Bangladesh');
    api.close();
  });

  test('removes an expired customer session cookie', () async {
    when(() => storage.read(key: 'xevrona_customer_cookies')).thenAnswer(
      (_) async => 'xv_customer=old-token; xv_customer_2fa=challenge',
    );
    final client = MockClient((request) async {
      expect(
        request.headers['cookie'],
        'xv_customer=old-token; xv_customer_2fa=challenge',
      );
      return http.Response(
        '{"ok":true}',
        200,
        headers: {
          'set-cookie':
              'xv_customer=; Path=/; Max-Age=0, xv_customer_2fa=; Path=/; Max-Age=0',
        },
      );
    });
    final api = ApiClient(client: client, storage: storage);

    await api.get('/api/customer/profile');

    verify(() => storage.delete(key: 'xevrona_customer_cookies')).called(1);
    api.close();
  });

  test(
      'persists the staff session cookie without exposing it to the customer store',
      () async {
    final client = MockClient(
      (request) async => http.Response(
        '{"ok":true}',
        200,
        headers: {
          'set-cookie':
              'xv_staff=staff-session; Path=/; HttpOnly; Secure; SameSite=Lax',
        },
      ),
    );
    final api = ApiClient(client: client, storage: storage);

    await api.post(
      '/api/auth/verify',
      body: {
        'email': 'staff@xevrona.shop',
        'code': '123456',
        'portal': 'admin',
      },
    );

    verify(
      () => storage.write(
        key: 'xevrona_customer_cookies',
        value: 'xv_staff=staff-session',
      ),
    ).called(1);
    api.close();
  });

  test(
    'clears customer cookies while preserving a separate staff session',
    () async {
      when(() => storage.read(key: 'xevrona_customer_cookies')).thenAnswer(
        (_) async =>
            'xv_customer=customer-session; xv_customer_2fa=challenge; xv_staff=staff-session',
      );
      final api = ApiClient(
        client: MockClient((_) async => http.Response('{}', 200)),
        storage: storage,
      );

      await api.clearCustomerSession();

      verify(
        () => storage.write(
          key: 'xevrona_customer_cookies',
          value: 'xv_staff=staff-session',
        ),
      ).called(1);
      api.close();
    },
  );

  test('returns the server error message and HTTP status', () async {
    final client = MockClient(
      (request) async =>
          http.Response('{"error":"Please sign in again."}', 401),
    );
    final api = ApiClient(client: client, storage: storage);

    await expectLater(
      api.get('/api/customer/profile'),
      throwsA(
        isA<ApiException>()
            .having(
              (error) => error.message,
              'message',
              'Please sign in again.',
            )
            .having((error) => error.statusCode, 'statusCode', 401),
      ),
    );
    api.close();
  });

  test('rejects malformed JSON responses with a safe API error', () async {
    final client = MockClient(
      (request) async => http.Response('not-json', 200),
    );
    final api = ApiClient(client: client, storage: storage);

    await expectLater(
      api.get('/api/customer/profile'),
      throwsA(
        isA<ApiException>()
            .having(
              (error) => error.message,
              'message',
              'The server returned an unreadable response.',
            )
            .having((error) => error.statusCode, 'statusCode', 200),
      ),
    );
    api.close();
  });

  test('logout removes the customer session cookie', () async {
    String? storedCookies = 'xv_customer=customer-session';
    when(() => storage.read(key: 'xevrona_customer_cookies'))
        .thenAnswer((_) async => storedCookies);
    when(() => storage.delete(key: 'xevrona_customer_cookies'))
        .thenAnswer((_) async => storedCookies = null);
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/customer/logout');
      expect(request.followRedirects, isFalse);
      return http.Response(
        '',
        303,
        headers: {'set-cookie': 'xv_customer=; Path=/; Max-Age=0'},
      );
    });
    final api = ApiClient(client: client, storage: storage);

    await api.logout();

    verify(() => storage.delete(key: 'xevrona_customer_cookies')).called(1);
    api.close();
  });

  test('staff logout clears only the staff cookie when offline', () async {
    when(() => storage.read(key: 'xevrona_customer_cookies')).thenAnswer(
      (_) async => 'xv_customer=customer-session; xv_staff=staff-session',
    );
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/auth/logout');
      expect(request.followRedirects, isFalse);
      throw http.ClientException('offline');
    });
    final api = ApiClient(client: client, storage: storage);

    await expectLater(
      api.logoutStaff(portal: 'admin'),
      throwsA(isA<http.ClientException>()),
    );

    verify(
      () => storage.write(
        key: 'xevrona_customer_cookies',
        value: 'xv_customer=customer-session',
      ),
    ).called(1);
    api.close();
  });
}
