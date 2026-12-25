
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_client.dart';

class ClientsService {
  final ApiClient _apiClient = ApiClient();

  Future<List<Map<String, dynamic>>> fetchClients() async {
    final response = await _send('GET', 'clients/');

    _checkResponse(response, 'load clients');

    final decoded = jsonDecode(response.body);

    if (decoded is! List) {
      throw const FormatException('Invalid clients response.');
    }

    return decoded.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid client item.');
      }

      return item;
    }).toList();
  }

  Future<Map<String, dynamic>> createClient(
    Map<String, dynamic> data,
  ) async {
    final response = await _send(
      'POST',
      'clients/',
      body: data,
    );

    _checkResponse(response, 'create client');

    return _parseObject(response);
  }

  Future<Map<String, dynamic>> updateClient(
    int clientId,
    Map<String, dynamic> data,
  ) async {
    final response = await _send(
      'PATCH',
      'clients/$clientId/',
      body: data,
    );

    _checkResponse(response, 'update client');

    return _parseObject(response);
  }

  Future<void> deleteClient(int clientId) async {
    final response = await _send(
      'DELETE',
      'clients/$clientId/',
    );

    _checkResponse(response, 'delete client');
  }

  Future<http.Response> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) {
    return _apiClient.send(
      method: method,
      path: path,
      body: body,
    );
  }

  Map<String, dynamic> _parseObject(http.Response response) {
    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid client response.');
    }

    return decoded;
  }

  void _checkResponse(http.Response response, String action) {
    if (response.statusCode == 401) {
      throw Exception('Your session has expired. Please log in again.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Unable to $action (HTTP ${response.statusCode}): ${response.body}',
      );
    }
  }
}
