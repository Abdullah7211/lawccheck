import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'token_storage.dart';

class ApiClient {
  final TokenStorage _tokenStorage = TokenStorage();

  static Future<String?>? _refreshFuture;

  Future<http.Response> send({
    required String method,
    required String path,
    Map<String, dynamic>? body,
    String? accessToken,
  }) async {
    final token = accessToken ?? await _tokenStorage.getAccessToken();

    final response = await _sendRequest(
      method: method,
      path: path,
      body: body,
      accessToken: token,
    );

    if (response.statusCode != 401) {
      return response;
    }

    final newAccessToken = await _refreshAccessToken();

    if (newAccessToken == null) {
      return response;
    }

    return _sendRequest(
      method: method,
      path: path,
      body: body,
      accessToken: newAccessToken,
    );
  }

  Future<http.Response> _sendRequest({
    required String method,
    required String path,
    Map<String, dynamic>? body,
    String? accessToken,
  }) async {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('${ApiConfig.baseUrl}$normalizedPath');

    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (accessToken != null && accessToken.isNotEmpty)
        'Authorization': 'Bearer $accessToken',
    };

    final request = http.Request(method.toUpperCase(), uri)
      ..headers.addAll(headers);

    if (body != null) {
      request.body = jsonEncode(body);
    }

    final client = http.Client();

    try {
      final streamedResponse = await client
          .send(request)
          .timeout(ApiConfig.requestTimeout);

      return await http.Response.fromStream(streamedResponse)
          .timeout(ApiConfig.requestTimeout);
    } finally {
      client.close();
    }
  }

  Future<String?> _refreshAccessToken() async {
    if (_refreshFuture != null) {
      return _refreshFuture!;
    }

    final future = _performTokenRefresh();
    _refreshFuture = future;

    try {
      return await future;
    } finally {
      _refreshFuture = null;
    }
  }

  Future<String?> _performTokenRefresh() async {
    final refreshToken = await _tokenStorage.getRefreshToken();

    if (refreshToken == null || refreshToken.isEmpty) {
      await _tokenStorage.clearTokens();
      return null;
    }

    try {
      final normalizedPath = 'auth/token/refresh/';
      final uri = Uri.parse('${ApiConfig.baseUrl}/$normalizedPath');

      final response = await http
          .post(
            uri,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'refresh': refreshToken}),
          )
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode != 200) {
        await _tokenStorage.clearTokens();
        return null;
      }

      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic>) {
        await _tokenStorage.clearTokens();
        return null;
      }

      final newAccessToken = data['access'];
      final newRefreshToken = data['refresh'] ?? refreshToken;

      if (newAccessToken is! String ||
          newAccessToken.isEmpty ||
          newRefreshToken is! String ||
          newRefreshToken.isEmpty) {
        await _tokenStorage.clearTokens();
        return null;
      }

      await _tokenStorage.saveTokens(
        accessToken: newAccessToken,
        refreshToken: newRefreshToken,
      );

      return newAccessToken;
    } catch (_) {
      return null;
    }
  }
}
