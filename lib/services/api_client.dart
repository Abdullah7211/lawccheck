
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class ApiClient {
  Future<http.Response> send({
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
}
