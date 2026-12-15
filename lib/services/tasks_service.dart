
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_client.dart';
import 'token_storage.dart';

class TasksService {
  final ApiClient _apiClient = ApiClient();
  final TokenStorage _tokenStorage = TokenStorage();

  Future<List<Map<String, dynamic>>> fetchTasks() async {
    final accessToken = await _getAccessToken();

    final response = await _send(
      'GET',
      'tasks/',
      accessToken,
    );

    return _parseList(response, 'tasks');
  }

  Future<Map<String, dynamic>> createTask(
    Map<String, dynamic> data,
  ) async {
    final accessToken = await _getAccessToken();

    final response = await _send(
      'POST',
      'tasks/',
      accessToken,
      body: data,
    );

    _checkResponse(response, 'create task');

    return _parseObject(response, 'created task');
  }

  Future<Map<String, dynamic>> updateTask(
    int taskId,
    Map<String, dynamic> data,
  ) async {
    final accessToken = await _getAccessToken();

    final response = await _send(
      'PATCH',
      'tasks/$taskId/',
      accessToken,
      body: data,
    );

    _checkResponse(response, 'update task');

    return _parseObject(response, 'updated task');
  }

  Future<void> deleteTask(int taskId) async {
    final accessToken = await _getAccessToken();

    final response = await _send(
      'DELETE',
      'tasks/$taskId/',
      accessToken,
    );

    _checkResponse(response, 'delete task');
  }

  Future<String> _getAccessToken() async {
    final accessToken = await _tokenStorage.getAccessToken();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception(
        'Your session has expired. Please log in again.',
      );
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

  Map<String, dynamic> _parseObject(
    http.Response response,
    String resource,
  ) {
    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw FormatException('Invalid $resource response.');
    }

    return decoded;
  }

  void _checkResponse(
    http.Response response,
    String resource,
  ) {
    if (response.statusCode == 401) {
      throw Exception(
        'Your session has expired. Please log in again.',
      );
    }

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw Exception(
        'Unable to $resource (HTTP ${response.statusCode}): '
        '${response.body}',
      );
    }
  }
}
