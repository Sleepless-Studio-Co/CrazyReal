import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/auth/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Unsigned JWT whose `exp` is [fromNow] away: enough for the client, which
/// only reads the expiry.
String jwtExpiringIn(Duration fromNow) {
  String part(Map<String, dynamic> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  final exp = DateTime.now().add(fromNow).millisecondsSinceEpoch ~/ 1000;
  return '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part({'sub': 1, 'exp': exp})}.sig';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const secureStorage = FlutterSecureStorage();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  group('AuthService session restoration', () {
    test('restores a session using the refresh token', () async {
      await secureStorage.write(key: 'refresh_token', value: 'refresh-token');

      final client = MockClient((request) async {
        expect(request.url.path, '/auth/refresh');
        expect(request.method, 'POST');
        expect(jsonDecode(request.body)['refresh_token'], 'refresh-token');

        return http.Response(
          jsonEncode({'access_token': 'new-access-token'}),
          200,
        );
      });

      final authService =
          AuthService(client: client, secureStorage: secureStorage);
      final restored = await authService.restoreSession();

      expect(restored, isTrue);

      expect(await secureStorage.read(key: 'access_token'), 'new-access-token');
      expect(await secureStorage.read(key: 'refresh_token'), 'refresh-token');
    });

    test('stores the rotated refresh token', () async {
      await secureStorage.write(key: 'refresh_token', value: 'old-refresh');

      final client = MockClient((_) async => http.Response(
            jsonEncode({
              'access_token': 'new-access',
              'refresh_token': 'new-refresh',
            }),
            201,
          ));

      final authService =
          AuthService(client: client, secureStorage: secureStorage);
      expect(await authService.restoreSession(), isTrue);
      expect(await secureStorage.read(key: 'refresh_token'), 'new-refresh');
      expect(await secureStorage.read(key: 'access_token'), 'new-access');
    });

    test('keeps the session when the server cannot be reached', () async {
      await secureStorage.write(key: 'access_token', value: 'access');
      await secureStorage.write(key: 'refresh_token', value: 'refresh');

      final client = MockClient((_) async {
        throw http.ClientException('no network');
      });

      final authService =
          AuthService(client: client, secureStorage: secureStorage);
      expect(await authService.restoreSession(), isTrue);
      expect(await secureStorage.read(key: 'refresh_token'), 'refresh');
      expect(await secureStorage.read(key: 'access_token'), 'access');
    });

    test('keeps the session on a server error', () async {
      await secureStorage.write(key: 'refresh_token', value: 'refresh');

      final client = MockClient((_) async => http.Response('oops', 502));

      final authService =
          AuthService(client: client, secureStorage: secureStorage);
      expect(await authService.restoreSession(), isTrue);
      expect(await secureStorage.read(key: 'refresh_token'), 'refresh');
    });

    test('ends the session when the server refuses the token', () async {
      await secureStorage.write(key: 'access_token', value: 'access');
      await secureStorage.write(key: 'refresh_token', value: 'revoked');

      final client = MockClient(
        (_) async => http.Response(jsonEncode({'statusCode': 401}), 401),
      );

      final authService =
          AuthService(client: client, secureStorage: secureStorage);
      expect(await authService.restoreSession(), isFalse);
      expect(await secureStorage.read(key: 'refresh_token'), isNull);
      expect(await secureStorage.read(key: 'access_token'), isNull);
    });

    test('concurrent refreshes share one request', () async {
      await secureStorage.write(key: 'refresh_token', value: 'old-refresh');

      var calls = 0;
      final gate = Completer<void>();
      final client = MockClient((_) async {
        calls++;
        await gate.future;
        return http.Response(
          jsonEncode({
            'access_token': 'new-access',
            'refresh_token': 'new-refresh',
          }),
          201,
        );
      });

      // Two instances, as the app creates one per service.
      final first = AuthService(client: client, secureStorage: secureStorage);
      final second = AuthService(client: client, secureStorage: secureStorage);
      final results = [first.restoreSession(), second.restoreSession()];
      gate.complete();

      expect(await Future.wait(results), [isTrue, isTrue]);
      expect(calls, 1);
      expect(await secureStorage.read(key: 'refresh_token'), 'new-refresh');
    });

    test('a 401 after another request rotated the token is not a logout',
        () async {
      await secureStorage.write(key: 'refresh_token', value: 'old-refresh');

      final client = MockClient((_) async {
        // Simulates a rotation saved while this request was on its way.
        await secureStorage.write(key: 'refresh_token', value: 'newer-refresh');
        await secureStorage.write(key: 'access_token', value: 'newer-access');
        return http.Response('{}', 401);
      });

      final authService =
          AuthService(client: client, secureStorage: secureStorage);
      expect(await authService.restoreSession(), isTrue);
      expect(await secureStorage.read(key: 'refresh_token'), 'newer-refresh');
    });
  });

  group('AuthService.getAccessToken', () {
    test('returns a token that is still valid without refreshing', () async {
      final token = jwtExpiringIn(const Duration(minutes: 10));
      await secureStorage.write(key: 'access_token', value: token);
      await secureStorage.write(key: 'refresh_token', value: 'refresh');

      final client = MockClient((_) async => fail('no refresh expected'));

      final authService =
          AuthService(client: client, secureStorage: secureStorage);
      expect(await authService.getAccessToken(), token);
    });

    test('refreshes a token about to expire', () async {
      await secureStorage.write(
        key: 'access_token',
        value: jwtExpiringIn(const Duration(seconds: 5)),
      );
      await secureStorage.write(key: 'refresh_token', value: 'refresh');

      final client = MockClient((_) async => http.Response(
            jsonEncode({
              'access_token': 'fresh-access',
              'refresh_token': 'fresh-refresh',
            }),
            201,
          ));

      final authService =
          AuthService(client: client, secureStorage: secureStorage);
      expect(await authService.getAccessToken(), 'fresh-access');
      expect(await secureStorage.read(key: 'refresh_token'), 'fresh-refresh');
    });

    test('falls back to the stored token when offline', () async {
      final expired = jwtExpiringIn(const Duration(seconds: -5));
      await secureStorage.write(key: 'access_token', value: expired);
      await secureStorage.write(key: 'refresh_token', value: 'refresh');

      final client = MockClient((_) async {
        throw http.ClientException('no network');
      });

      final authService =
          AuthService(client: client, secureStorage: secureStorage);
      expect(await authService.getAccessToken(), expired);
    });

    test('logout revokes the stored refresh token without rotating it',
        () async {
      await secureStorage.write(
        key: 'access_token',
        value: jwtExpiringIn(const Duration(seconds: 5)),
      );
      await secureStorage.write(key: 'refresh_token', value: 'live-refresh');

      final paths = <String>[];
      String? revoked;
      final client = MockClient((request) async {
        paths.add(request.url.path);
        revoked = jsonDecode(request.body)['refresh_token'] as String?;
        return http.Response('{}', 200);
      });

      final authService =
          AuthService(client: client, secureStorage: secureStorage);
      await authService.logout();

      expect(paths, ['/auth/logout']);
      expect(revoked, 'live-refresh');
      expect(await secureStorage.read(key: 'refresh_token'), isNull);
    });
  });
}
