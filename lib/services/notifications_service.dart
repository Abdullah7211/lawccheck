import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_client.dart';
import 'token_storage.dart';

class NotificationsService {
  final ApiClient _apiClient = ApiClient();
  final TokenStorage _tokenStorage = TokenStorage();

  Future<List<Map<String, dynamic>>> fetchNotifications({bool? isRead}) async {
    final accessToken = await _getAccessToken();

    final query = isRead == null ? '' : '?is_read=${isRead ? 'true' : 'false'}';

    final response = await _send('GET', 'notifications/$query', accessToken);

    return _parseList(response);
  }

  Future<int> fetchUnreadCount() async {
    final accessToken = await _getAccessToken();

    final response = await _send(
      'GET',
      'notifications/unread_count/',
      accessToken,
    );

    _checkResponse(response, 'fetch unread count');

    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw FormatException('Invalid unread count response.');
    }

    return decoded['unread_count'] as int? ?? 0;
  }

  Future<Map<String, dynamic>> markAsRead(int notificationId) async {
    final accessToken = await _getAccessToken();

    final response = await _send(
      'PATCH',
      'notifications/$notificationId/',
      accessToken,
      body: {'is_read': true},
    );

    _checkResponse(response, 'mark notification as read');

    return _parseObject(response);
  }

  Future<void> markAllAsRead() async {
    final accessToken = await _getAccessToken();

    final response = await _send(
      'POST',
      'notifications/mark_all_read/',
      accessToken,
    );

    _checkResponse(response, 'mark all notifications as read');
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

  List<Map<String, dynamic>> _parseList(http.Response response) {
    _checkResponse(response, 'fetch notifications');

    final decoded = jsonDecode(response.body);

    if (decoded is! List) {
      throw FormatException('Invalid notifications response.');
    }

    return decoded.map((item) {
      if (item is! Map<String, dynamic>) {
        throw FormatException('Invalid notification item.');
      }

      return item;
    }).toList();
  }

  Map<String, dynamic> _parseObject(http.Response response) {
    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw FormatException('Invalid notification response.');
    }

    return decoded;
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
