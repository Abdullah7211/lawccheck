
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_client.dart';
import 'token_storage.dart';
import 'package:flutter/foundation.dart';

class DashboardData {
  final Map<String, dynamic> profile;
  final List<Map<String, dynamic>> hearings;
  final List<Map<String, dynamic>> cases;
  final List<Map<String, dynamic>> tasks;

  const DashboardData({
    required this.profile,
    required this.hearings,
    required this.cases,
    required this.tasks,
  });
}

class DashboardService {
  final ApiClient _apiClient = ApiClient();
  final TokenStorage _tokenStorage = TokenStorage();

  Future<List<Map<String, dynamic>>> fetchHearings({
  required int caseId,
}) async {
  final accessToken = await _tokenStorage.getAccessToken();

  if (accessToken == null || accessToken.isEmpty) {
    throw Exception('Your session has expired. Please log in again.');
  }

  final response = await _get('hearings/', accessToken);

  debugPrint('HEARINGS API STATUS: ${response.statusCode}');
  debugPrint('HEARINGS API BODY: ${response.body}');
  debugPrint('CURRENT CASE ID: $caseId');

  final hearings = _parseList(response, 'hearings');

  debugPrint('TOTAL HEARINGS: ${hearings.length}');

  for (final hearing in hearings) {
    debugPrint(
      'HEARING ID: ${hearing['id']} | CASE ID: ${hearing['case']}',
    );
  }

  final filtered = hearings.where((hearing) {
    return hearing['case']?.toString() == caseId.toString();
  }).toList();

  debugPrint('MATCHED HEARINGS: ${filtered.length}');

  return filtered;
}


  Future<Map<String, dynamic>> createHearing({
    required int caseId,
    required String hearingDate,
    String? hearingTime,
    String courtName = '',
    String judgeName = '',
    String status = 'scheduled',
    String outcome = '',
    String notes = '',
  }) async {
    final accessToken = await _tokenStorage.getAccessToken();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Your session has expired. Please log in again.');
    }

    final response = await _apiClient.send(
      method: 'POST',
      path: 'hearings/',
      accessToken: accessToken,
      body: {
        'case': caseId,
        'hearing_date': hearingDate,
        'hearing_time': hearingTime,
        'court_name': courtName,
        'judge_name': judgeName,
        'status': status,
        'outcome': outcome,
        'notes': notes,
      },
    );

    return _parseObject(response, 'hearing');
  }

  Future<Map<String, dynamic>> updateHearing({
    required int hearingId,
    required int caseId,
    required String hearingDate,
    String? hearingTime,
    String courtName = '',
    String judgeName = '',
    String status = 'scheduled',
    String outcome = '',
    String notes = '',
  }) async {
    final accessToken = await _tokenStorage.getAccessToken();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Your session has expired. Please log in again.');
    }

    final response = await _apiClient.send(
      method: 'PATCH',
      path: 'hearings/$hearingId/',
      accessToken: accessToken,
      body: {
        'case': caseId,
        'hearing_date': hearingDate,
        'hearing_time': hearingTime,
        'court_name': courtName,
        'judge_name': judgeName,
        'status': status,
        'outcome': outcome,
        'notes': notes,
      },
    );

    return _parseObject(response, 'hearing');
  }

  Future<void> deleteHearing(int hearingId) async {
    final accessToken = await _tokenStorage.getAccessToken();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Your session has expired. Please log in again.');
    }

    final response = await _apiClient.send(
      method: 'DELETE',
      path: 'hearings/$hearingId/',
      accessToken: accessToken,
    );

    _checkResponse(response, 'hearing');
  }


  Future<DashboardData> fetchDashboard() async {
    final accessToken = await _tokenStorage.getAccessToken();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Your session has expired. Please log in again.');
    }

    final responses = await Future.wait([
      _get('auth/profile/', accessToken),
      _get('hearings/', accessToken),
      _get('cases/', accessToken),
      _get('tasks/', accessToken),
    ]);

    return DashboardData(
      profile: _parseObject(responses[0], 'profile'),
      hearings: _parseList(responses[1], 'hearings'),
      cases: _parseList(responses[2], 'cases'),
      tasks: _parseList(responses[3], 'tasks'),
    );
  }

  Future<http.Response> _get(String path, String accessToken) {
    return _apiClient.send(
      method: 'GET',
      path: path,
      accessToken: accessToken,
    );
  }

  Map<String, dynamic> _parseObject(
    http.Response response,
    String resource,
  ) {
    _checkResponse(response, resource);

    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw FormatException('Invalid $resource response.');
    }

    return decoded;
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
        'Unable to load $resource (HTTP ${response.statusCode}).',
      );
    }
  }
}
