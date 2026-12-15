import 'dart:convert';
import 'package:http/http.dart' as http;
import '../auth/auth_service.dart';
import '../utils/media_url.dart';
import 'api_exception.dart';

class FriendService {
  final String baseUrl = '$apiBaseUrl/friends';
  final AuthService _authService = AuthService();

  Future<String> _getToken() async {
    final token = await _authService.getAccessToken();
    return token ?? '';
  }

  Future<Map<String, String>> _headers() async {
    final token = await _getToken();
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  Future<void> sendRequest(String username) async {
    final response = await http.post(
      Uri.parse('$baseUrl/request/${Uri.encodeComponent(username)}'),
      headers: await _headers(),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw buildApiException(response);
    }
  }

  Future<void> acceptRequest(int requestId) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/accept/$requestId'),
      headers: await _headers(),
    );

    if (response.statusCode != 200) {
      throw buildApiException(response);
    }
  }

  Future<void> rejectRequest(int requestId) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/reject/$requestId'),
      headers: await _headers(),
    );

    if (response.statusCode != 200) {
      throw buildApiException(response);
    }
  }

  Future<void> blockUser(String username) async {
    final response = await http.post(
      Uri.parse('$baseUrl/block/${Uri.encodeComponent(username)}'),
      headers: await _headers(),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw buildApiException(response);
    }
  }

  Future<List<dynamic>> getBlockedUsers() async {
    final response = await http.get(
      Uri.parse('$baseUrl/blocked'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw buildApiException(response);
  }

  Future<void> unblockUser(int userId) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/blocked/$userId'),
      headers: await _headers(),
    );

    if (response.statusCode != 200) {
      throw buildApiException(response);
    }
  }

  Future<List<dynamic>> searchUsers(String query) async {
    final response = await http.get(
      Uri.parse('$apiBaseUrl/users/search?q=${Uri.encodeQueryComponent(query)}'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw buildApiException(response);
  }

  Future<List<dynamic>> getFriends() async {
    final response = await http.get(Uri.parse(baseUrl), headers: await _headers());

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw buildApiException(response);
  }

  Future<List<dynamic>> getPendingRequests() async {
    final response = await http.get(Uri.parse('$baseUrl/requests'), headers: await _headers());

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw buildApiException(response);
  }
}
