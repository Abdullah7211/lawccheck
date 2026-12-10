
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_client.dart';
import 'token_storage.dart';

class CasesData {
  final List<Map<String, dynamic>> cases;
  final List<Map<String, dynamic>> clients;

  const CasesData({
    required this.cases,
    required this.clients,
  });
}

class CasesService {
  final ApiClient _apiClient = ApiClient();
  final TokenStorage _tokenStorage = TokenStorage();

  Future<CasesData> fetchCasesData() async {
    final accessToken = await _getAccessToken();

    final responses = await Future.wait([
      _send('GET', 'cases/', accessToken),
      _send('GET', 'clients/', accessToken),
    ]);

    return CasesData(
      cases: _parseList(responses[0], 'cases'),
      clients: _parseList(responses[1], 'clients'),
    );
  }

  Future<Map<String, dynamic>> createCase(
    Map<String, dynamic> data,
  ) async {
    final accessToken = await _getAccessToken();

    final response = await _send(
      'POST',
      'cases/',
      accessToken,
      body: data,
    );

    _checkResponse(response, 'create case');

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid created case response.');
    }

    return decoded;
  }

  Future<Map<String, dynamic>> updateCase(
    int caseId,
    Map<String, dynamic> data,
  ) async {
    final accessToken = await _getAccessToken();

    final response = await _send(
      'PATCH',
      'cases/$caseId/',
      accessToken,
      body: data,
    );

    _checkResponse(response, 'update case');

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid updated case response.');
    }

    return decoded;
  }

  Future<String> _getAccessToken() async {
    final accessToken = await _tokenStorage.getAccessToken();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Your session has expired. Please log in again.');
    }

    return accessToken;
  }

  Future<http.Response> _send(
    String method,
    String path,
    String accessToken, {
    Map<String, dynamic>? body,
  }) {
    return _apiClient.send(
      method: method,
      path: path,
      body: body,
      accessToken: accessToken,
    );
  }

  List<Map<String, dynamic>> _parseList(
    http.Response response,
    String resource,
  ) {
    _checkResponse(response, resource);

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw FormatException('Invalid $resource response.');
    }

    return decoded.map((item) {
      if (item is! Map<String, dynamic>) {
        throw FormatException('Invalid item in $resource response.');
      }
      return item;
    }).toList();
  }

  void _checkResponse(http.Response response, String resource) {
    if (response.statusCode == 401) {
      throw Exception('Your session has expired. Please log in again.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Unable to $resource (HTTP ${response.statusCode}): '
        '${response.body}',
      );
    }
  }
}
