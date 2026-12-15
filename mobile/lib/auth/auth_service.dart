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

/// How a call to `/auth/refresh` ended.
enum RefreshOutcome {
  /// New tokens saved.
  refreshed,

  /// The server refused the refresh token: the session is over.
  rejected,

  /// Network or server error: the session may still be valid, retry later.
  unavailable,
}

class AuthService {
  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userKey = 'user';

  /// Google Sign-In must be initialized exactly once per process.
  static bool _googleInitialized = false;

  /// The server rotates the refresh token on each use: two refreshes sent at
  /// once with the same token would make the second one fail. Every
  /// AuthService instance shares this in-flight refresh.
  static Future<RefreshOutcome>? _refreshInFlight;

  /// An access token this close to its expiry is refreshed before use.
  static const Duration _expiryMargin = Duration(seconds: 30);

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
    // Read as stored: a refresh here would rotate the refresh token, and the
    // one revoked below would no longer be the live one.
    final accessToken = await _secureStorage.read(key: _accessTokenKey);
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

  /// Returns the stored access token, refreshed first when it is about to
  /// expire (or missing, with [refreshIfNeeded]). If the refresh cannot reach
  /// the server, the stored token is returned as is.
  Future<String?> getAccessToken({bool refreshIfNeeded = false}) async {
    final currentToken = await _secureStorage.read(key: _accessTokenKey);
    final hasToken = currentToken != null && currentToken.isNotEmpty;
    final needsRefresh = hasToken
        ? _expiresWithin(currentToken, _expiryMargin)
        : refreshIfNeeded;
    if (!needsRefresh) {
      return currentToken;
    }

    final refreshToken = await _secureStorage.read(key: _refreshTokenKey);
    if (refreshToken == null || refreshToken.isEmpty) {
      return currentToken;
    }

    final outcome = await refreshSession();
    if (outcome == RefreshOutcome.refreshed) {
      return _secureStorage.read(key: _accessTokenKey);
    }
    if (outcome == RefreshOutcome.rejected) {
      return null;
    }
    return currentToken;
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

  /// Refreshes the session at startup or after a 401.
  ///
  /// Only a refusal from the server ends the session. A network error (no
  /// signal, server restarting) keeps the stored tokens so the user is not
  /// logged out for being offline.
  Future<bool> restoreSession() async {
    final refreshToken = await _secureStorage.read(key: _refreshTokenKey);
    if (refreshToken == null || refreshToken.isEmpty) {
      return false;
    }

    // A rejected refresh has already cleared the stored session.
    return await refreshSession() != RefreshOutcome.rejected;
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

  /// Exchanges the stored refresh token for new tokens. Concurrent calls
  /// share one request (see [_refreshInFlight]).
  Future<RefreshOutcome> refreshSession() {
    return _refreshInFlight ??=
        _doRefresh().whenComplete(() => _refreshInFlight = null);
  }

  Future<RefreshOutcome> _doRefresh() async {
    final refreshToken = await _secureStorage.read(key: _refreshTokenKey);
    if (refreshToken == null || refreshToken.isEmpty) {
      return RefreshOutcome.rejected;
    }

    final http.Response response;
    try {
      response = await _client.post(
        Uri.parse('$baseUrl/auth/refresh'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refresh_token': refreshToken}),
      );
    } catch (_) {
      return RefreshOutcome.unavailable;
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      // Another AuthService (or a previous app run) may have rotated the
      // token in the meantime: the session is fine if a newer one is stored.
      final stored = await _secureStorage.read(key: _refreshTokenKey);
      if (stored != null && stored.isNotEmpty && stored != refreshToken) {
        return RefreshOutcome.refreshed;
      }
      // Drop it now: sending a refused token again would look like token
      // theft to the server, which then revokes the user's other sessions.
      await _clearTokens();
      return RefreshOutcome.rejected;
    }

    if (response.statusCode != 200 && response.statusCode != 201) {
      return RefreshOutcome.unavailable;
    }

    try {
      final data = _decodeResponseMap(response.body);
      final accessToken =
          _extractToken(data, ['access_token', 'accessToken', 'token']);
      if (accessToken == null) {
        return RefreshOutcome.unavailable;
      }
      // The server sends a new refresh token when rotation is on; the one
      // just used is revoked. Without rotation it keeps the old one.
      final newRefreshToken =
          _extractToken(data, ['refresh_token', 'refreshToken']) ??
              refreshToken;
      await _saveTokens(accessToken, newRefreshToken);
      return RefreshOutcome.refreshed;
    } catch (_) {
      return RefreshOutcome.unavailable;
    }
  }

  /// True when [token] is a JWT whose `exp` falls within [margin] from now.
  /// Anything that cannot be decoded is treated as still valid: the server
  /// has the last word with a 401.
  static bool _expiresWithin(String token, Duration margin) {
    final parts = token.split('.');
    if (parts.length != 3) return false;
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      final exp = payload is Map ? payload['exp'] : null;
      if (exp is! num) return false;
      final expiry =
          DateTime.fromMillisecondsSinceEpoch((exp * 1000).round());
      return DateTime.now().add(margin).isAfter(expiry);
    } catch (_) {
      return false;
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
