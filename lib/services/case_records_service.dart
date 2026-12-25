
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_client.dart';
import 'token_storage.dart';

class CaseRecordsService {
  final ApiClient _apiClient = ApiClient();
  final TokenStorage _tokenStorage = TokenStorage();

  Future<String> _getAccessToken() async {
    final token = await _tokenStorage.getAccessToken();

    if (token == null || token.isEmpty) {
      throw Exception('Your session has expired. Please log in again.');
    }

    return token;
  }

  Future<http.Response> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final token = await _getAccessToken();

    return _apiClient.send(
      method: method,
      path: path,
      body: body,
      accessToken: token,
    );
  }

  void _checkResponse(http.Response response, String action) {
    if (response.statusCode == 401) {
      throw Exception('Your session has expired. Please log in again.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Unable to $action (HTTP ${response.statusCode}): '
        '${response.body}',
      );
    }
  }

  List<Map<String, dynamic>> _parseList(
    http.Response response,
    String resource,
  ) {
    _checkResponse(response, 'load $resource');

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
    String action,
  ) {
    _checkResponse(response, action);

    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw FormatException('Invalid response while trying to $action.');
    }

    return decoded;
  }

  // ---------------- CASE EXPENSES ----------------

  Future<List<Map<String, dynamic>>> fetchExpenses(int caseId) async {
    final response = await _send('GET', 'case-expenses/');

    return _parseList(response, 'expenses')
        .where((item) => item['case'].toString() == caseId.toString())
        .toList();
  }

  Future<Map<String, dynamic>> createExpense(
    int caseId,
    Map<String, dynamic> data,
  ) async {
    final response = await _send(
      'POST',
      'case-expenses/',
      body: {
        ...data,
        'case': caseId,
      },
    );

    return _parseObject(response, 'create expense');
  }

  Future<Map<String, dynamic>> updateExpense(
    int expenseId,
    int caseId,
    Map<String, dynamic> data,
  ) async {
    final response = await _send(
      'PATCH',
      'case-expenses/$expenseId/',
      body: {
        ...data,
        'case': caseId,
      },
    );

    return _parseObject(response, 'update expense');
  }

  Future<void> deleteExpense(int expenseId) async {
    final response = await _send(
      'DELETE',
      'case-expenses/$expenseId/',
    );

    _checkResponse(response, 'delete expense');
  }

  // ---------------- CASE NOTES ----------------

  Future<List<Map<String, dynamic>>> fetchNotes(int caseId) async {
    final response = await _send('GET', 'case-notes/');

    return _parseList(response, 'notes')
        .where((item) => item['case'].toString() == caseId.toString())
        .toList();
  }

  Future<Map<String, dynamic>> createNote(
    int caseId,
    String content,
  ) async {
    final response = await _send(
      'POST',
      'case-notes/',
      body: {
        'case': caseId,
        'content': content,
      },
    );

    return _parseObject(response, 'create note');
  }

  Future<Map<String, dynamic>> updateNote(
    int noteId,
    int caseId,
    String content,
  ) async {
    final response = await _send(
      'PATCH',
      'case-notes/$noteId/',
      body: {
        'case': caseId,
        'content': content,
      },
    );

    return _parseObject(response, 'update note');
  }

  Future<void> deleteNote(int noteId) async {
    final response = await _send(
      'DELETE',
      'case-notes/$noteId/',
    );

    _checkResponse(response, 'delete note');
  }
}
