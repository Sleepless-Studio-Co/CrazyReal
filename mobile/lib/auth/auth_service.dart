import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_exception.dart';
import '../locale_notifier.dart';

class AuthService {
  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userKey = 'user';

  /// Google Sign-In must be initialized exactly once per process.
  static bool _googleInitialized = false;

  final http.Client _client;
  final FlutterSecureStorage _secureStorage;

  AuthService({http.Client? client, FlutterSecureStorage? secureStorage})
      : _client = client ?? http.Client(),
        _secureStorage = secureStorage ?? const FlutterSecureStorage();

  String get baseUrl {
    try {
      return dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000';
    } catch (_) {
      return 'http://localhost:3000';
    }
  }

  Future<Map<String, dynamic>?> login(String email, String password) async {
    final response = await _unauthedPost('/auth/login', {
      'email': email,
      'password': password,
    });

    final data = _decodeResponseMap(response.body);
    await _persistSession(data);
    return data;
  }

  /// Runs the native Google Sign-In flow and exchanges the Google ID token for
  /// a CrazyReal session.
  ///
  /// Throws [GoogleSignInCancelledException] when the user dismisses the sheet.
  Future<Map<String, dynamic>?> loginWithGoogle() async {
    await _ensureGoogleInitialized();

    final googleSignIn = GoogleSignIn.instance;
    if (!googleSignIn.supportsAuthenticate()) {
      throw ApiException('Google Sign-In is not supported on this platform');
    }

    final GoogleSignInAccount account;
    try {
      account = await googleSignIn.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw GoogleSignInCancelledException();
      }
      final detail = e.description?.trim();
      throw ApiException(
        detail != null && detail.isNotEmpty
            ? 'Google sign-in failed: $detail'
            : 'Google sign-in failed (${e.code.name})',
      );
    }

    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw ApiException(
        'Google did not return an ID token. Check the server client ID configuration.',
      );
    }

    final response = await _unauthedPost('/auth/google', {'idToken': idToken});
    final data = _decodeResponseMap(response.body);
    await _persistSession(data);
    return data;
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;

    final clientId = dotenv.env['GOOGLE_CLIENT_ID'];
    final serverClientId = dotenv.env['GOOGLE_SERVER_CLIENT_ID'];
    final hasClientId = clientId != null && clientId.isNotEmpty;
    final hasServerClientId =
        serverClientId != null && serverClientId.isNotEmpty;

    // Android requires the Web client ID as the ID-token audience.
    if (Platform.isAndroid && !hasServerClientId) {
      throw ApiException(
        'Google sign-in is not configured: set GOOGLE_SERVER_CLIENT_ID '
        '(your Web client ID) in mobile/.env',
      );
    }

    await GoogleSignIn.instance.initialize(
      clientId: hasClientId ? clientId : null,
      serverClientId: hasServerClientId ? serverClientId : null,
    );
    _googleInitialized = true;
  }

  Future<Map<String, dynamic>?> register(
    String email,
    String password,
    String username,
  ) async {
    final response = await _unauthedPost('/auth/register', {
      'email': email,
      'password': password,
      'username': username,
    });

    final data = _decodeResponseMap(response.body);
    await _persistSession(data);
    return data;
  }

  Future<void> _persistSession(Map<String, dynamic> data) async {
    final accessToken =
        _extractToken(data, ['access_token', 'accessToken', 'token']);
    final refreshToken = _extractToken(data, ['refresh_token', 'refreshToken']);
    if (accessToken == null || refreshToken == null) {
      throw ApiException('Auth response missing tokens');
    }
    await _saveTokens(accessToken, refreshToken);
    await _saveUserIfPresent(data['user']);
  }

  Future<void> logout() async {
    final refreshToken = await getRefreshToken();
    final accessToken = await getAccessToken();
    if (refreshToken != null) {
      try {
        await _client.post(
          Uri.parse('$baseUrl/auth/logout'),
          headers: {
            'Content-Type': 'application/json',
            if (accessToken != null) 'Authorization': 'Bearer $accessToken',
          },
          body: jsonEncode({'refresh_token': refreshToken}),
        );
      } catch (e) {
        // Ignore logout errors
      }
    }
    await _clearTokens();
    await _signOutGoogleIfNeeded();
  }

  Future<void> registerDeviceToken(String token, String platform) async {
    await _authedJson('POST', '/users/device-token', body: {
      'token': token,
      'platform': platform,
    });
  }

  Future<void> deleteDeviceToken(String token) async {
    try {
      await _authedJson('DELETE', '/users/device-token',
          body: {'token': token});
    } catch (_) {
      // The access token may already be expired during logout.
    }
  }

  Future<String?> getAccessToken({bool refreshIfNeeded = false}) async {
    final currentToken = await _secureStorage.read(key: _accessTokenKey);
    if (!refreshIfNeeded || (currentToken != null && currentToken.isNotEmpty)) {
      return currentToken;
    }

    final refreshToken = await _secureStorage.read(key: _refreshTokenKey);
    if (refreshToken == null || refreshToken.isEmpty) {
      return currentToken;
    }

    return _refreshAccessToken(refreshToken);
  }

  /// Signs the current Google account out of the SDK, if it was initialized.
  Future<void> _signOutGoogleIfNeeded() async {
    if (!_googleInitialized) return;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // A Google sign-out failure must never block the app logout.
    }
  }

  Future<String?> getRefreshToken() async {
    return _secureStorage.read(key: _refreshTokenKey);
  }

  Future<Map<String, dynamic>?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_userKey);
    if (userJson != null) {
      return jsonDecode(userJson);
    }
    return null;
  }

  Future<bool> isLoggedIn() async {
    final restored = await restoreSession();
    if (restored) {
      return true;
    }

    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }

  Future<bool> restoreSession() async {
    final refreshToken = await _secureStorage.read(key: _refreshTokenKey);
    if (refreshToken == null || refreshToken.isEmpty) {
      return false;
    }

    final token = await _refreshAccessToken(refreshToken);
    if (token == null || token.isEmpty) {
      await _clearTokens();
      return false;
    }

    return true;
  }

  /// Fetches the current profile from the API and refreshes the cached user.
  /// Returns null when unauthenticated.
  Future<Map<String, dynamic>?> fetchProfile() async {
    final token = await getAccessToken();
    if (token == null || token.isEmpty) {
      return null;
    }

    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/auth/me'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 401) {
        return null;
      }

      if (response.statusCode != 200) {
        throw buildApiException(response);
      }

      final data = _decodeResponseMap(response.body);
      await _saveUser(data);
      return data;
    } on SocketException catch (e) {
      throw Exception('Network error: $e');
    } on http.ClientException catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// Asks the backend to resend the email-verification message.
  Future<void> resendVerificationEmail() async {
    final token = await getAccessToken();
    if (token == null || token.isEmpty) {
      throw Exception('Unauthorized');
    }

    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/auth/resend-verification'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 401) {
        throw Exception('Unauthorized');
      }

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw buildApiException(response);
      }
    } on SocketException catch (e) {
      throw Exception('Network error: $e');
    } on http.ClientException catch (e) {
      throw Exception('Network error: $e');
    }
  }

  Future<void> _saveTokens(String accessToken, String refreshToken) async {
    await _secureStorage.write(key: _accessTokenKey, value: accessToken);
    await _secureStorage.write(key: _refreshTokenKey, value: refreshToken);
  }

  Future<void> _updateAccessToken(String accessToken) async {
    final refreshToken = await getRefreshToken();
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _saveTokens(accessToken, refreshToken);
      return;
    }

    await _secureStorage.write(key: _accessTokenKey, value: accessToken);
  }

  Future<void> _saveUser(Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user));
  }

  Future<void> _saveUserIfPresent(dynamic user) async {
    if (user is Map<String, dynamic>) {
      await _saveUser(user);
    }
  }

  Future<Map<String, dynamic>> updateProfile({
    String? email,
    String? username,
  }) async {
    final payload = <String, dynamic>{};
    if (email != null && email.isNotEmpty) {
      payload['email'] = email;
    }
    if (username != null && username.isNotEmpty) {
      payload['username'] = username;
    }

    if (payload.isEmpty) {
      throw ApiException('No updates provided');
    }

    final data = await _authedJson('PATCH', '/auth/me', body: payload);
    final accessToken =
        _extractToken(data, ['access_token', 'accessToken', 'token']);
    if (accessToken != null) {
      await _updateAccessToken(accessToken);
    }
    await _saveUserIfPresent(data['user']);
    return data;
  }

  Future<Map<String, dynamic>> updateAvatarKey(String avatarKey) async {
    final data = await _authedJson(
      'PATCH',
      '/users/me/avatar',
      body: {'avatarKey': avatarKey},
    );
    await _saveUserIfPresent(data['user']);
    return data;
  }

  Future<Map<String, dynamic>> clearAvatar() async {
    final data = await _authedJson('DELETE', '/users/me/avatar');
    await _saveUserIfPresent(data['user']);
    return data;
  }

  Future<Map<String, dynamic>> updatePrivacy(bool isPrivate) async {
    final data = await _authedJson(
      'PATCH',
      '/users/me/privacy',
      body: {'isPrivate': isPrivate},
    );
    await _saveUserIfPresent(data['user']);
    return data;
  }

  Future<Map<String, dynamic>> updateNotificationPreferences({
    required bool notifyGroupMessages,
    required bool notifyChallengeReminders,
    required bool notifyFriendRequests,
    required bool notifyNewChallenges,
  }) async {
    final data = await _authedJson(
      'PATCH',
      '/users/me/notifications',
      body: {
        'notifyGroupMessages': notifyGroupMessages,
        'notifyChallengeReminders': notifyChallengeReminders,
        'notifyFriendRequests': notifyFriendRequests,
        'notifyNewChallenges': notifyNewChallenges,
      },
    );
    await _saveUserIfPresent(data['user']);
    return data;
  }

  Future<Map<String, dynamic>> uploadAvatarImage({
    required Uint8List bytes,
    required String filename,
  }) async {
    final token = await getAccessToken();
    if (token == null || token.isEmpty) {
      throw UnauthorizedException();
    }

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/users/me/avatar'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: filename),
      );

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw buildApiException(response);
      }

      final data = _decodeResponseMap(response.body);
      await _saveUserIfPresent(data['user']);
      return data;
    } on SocketException catch (e) {
      throw ApiException('Network error: $e');
    } on http.ClientException catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  Future<void> deleteAccount() async {
    await _authedJson('DELETE', '/users/me');
    await _clearTokens();
    await _signOutGoogleIfNeeded();
  }

  // ─── Shared request helpers ────────────────────────────────────────────────

  /// Authenticated JSON request. Throws [UnauthorizedException] when no token
  /// is stored or the server replies 401, and [ApiException] for other errors.
  Future<Map<String, dynamic>> _authedJson(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final token = await getAccessToken();
    if (token == null || token.isEmpty) {
      throw UnauthorizedException();
    }

    final uri = Uri.parse('$baseUrl$path');
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      ...localeHeaders(),
    };
    final encodedBody = body == null ? null : jsonEncode(body);

    http.Response response;
    try {
      switch (method) {
        case 'POST':
          response =
              await _client.post(uri, headers: headers, body: encodedBody);
          break;
        case 'PATCH':
          response =
              await _client.patch(uri, headers: headers, body: encodedBody);
          break;
        case 'DELETE':
          response =
              await _client.delete(uri, headers: headers, body: encodedBody);
          break;
        default:
          response = await _client.get(uri, headers: headers);
      }
    } on SocketException catch (e) {
      throw ApiException('Network error: $e');
    } on http.ClientException catch (e) {
      throw ApiException('Network error: $e');
    }

    // buildApiException maps 401 → UnauthorizedException.
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw buildApiException(response);
    }

    if (response.body.isEmpty) return <String, dynamic>{};
    return _decodeResponseMap(response.body);
  }

  Future<http.Response> _unauthedPost(
    String path,
    Map<String, dynamic> body,
  ) async {
    http.Response response;
    try {
      response = await _client.post(
        Uri.parse('$baseUrl$path'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
    } on SocketException catch (e) {
      throw ApiException('Network error: $e');
    } on http.ClientException catch (e) {
      throw ApiException('Network error: $e');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw buildApiException(response);
    }
    return response;
  }

  Future<void> _clearTokens() async {
    await _secureStorage.delete(key: _accessTokenKey);
    await _secureStorage.delete(key: _refreshTokenKey);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
  }

  // static : AuthService est instancié à plusieurs endroits.
  static Future<String?>? _refreshInFlight;

  /// Le serveur fait tourner le refresh token à chaque appel (S8) : deux
  /// refresh simultanés avec le même token, et le second serait refusé. On
  /// partage donc l'appel en cours.
  Future<String?> _refreshAccessToken(String refreshToken) {
    return _refreshInFlight ??= _doRefreshAccessToken(refreshToken)
        .whenComplete(() => _refreshInFlight = null);
  }

  /// Token d'accès valable au moins 30 s, rafraîchi sinon. Pour les sockets,
  /// que le serveur coupe à l'expiration du token (S13).
  Future<String?> getFreshAccessToken() async {
    final current = await _secureStorage.read(key: _accessTokenKey);
    if (current != null && !_expiresSoon(current)) return current;
    final refreshToken = await _secureStorage.read(key: _refreshTokenKey);
    if (refreshToken == null || refreshToken.isEmpty) return current;
    return await _refreshAccessToken(refreshToken) ?? current;
  }

  static bool _expiresSoon(String jwt) {
    try {
      final payload = jwt.split('.')[1];
      final json = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(payload))),
      ) as Map<String, dynamic>;
      final exp = json['exp'];
      if (exp is! num) return false;
      final expiry = DateTime.fromMillisecondsSinceEpoch(exp.toInt() * 1000);
      return DateTime.now()
          .isAfter(expiry.subtract(const Duration(seconds: 30)));
    } catch (_) {
      return true;
    }
  }

  Future<String?> _doRefreshAccessToken(String refreshToken) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/auth/refresh'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refresh_token': refreshToken}),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        return null;
      }

      final data = _decodeResponseMap(response.body);
      final accessToken =
          _extractToken(data, ['access_token', 'accessToken', 'token']);
      if (accessToken == null || accessToken.isEmpty) {
        return null;
      }

      // Nouveau refresh token (rotation). Repli sur l'ancien pour une API
      // pas encore à jour.
      final newRefreshToken =
          _extractToken(data, ['refresh_token', 'refreshToken']) ??
              refreshToken;
      await _saveTokens(accessToken, newRefreshToken);
      return accessToken;
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> _decodeResponseMap(String body) {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw ApiException('Unexpected response format');
  }

  String? _extractToken(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is String && value.isNotEmpty) {
        return value;
      }
    }
    return null;
  }
}
