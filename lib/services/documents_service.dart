import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../config/api_config.dart';
import 'token_storage.dart';

class DocumentsService {
  final TokenStorage _tokenStorage = TokenStorage();

  String get _baseUrl => ApiConfig.baseUrl.replaceAll(RegExp(r'/+$'), '');

  Future<String> _getAccessToken() async {
    final token = await _tokenStorage.getAccessToken();

    if (token == null || token.isEmpty) {
      throw Exception('Your session has expired. Please log in again.');
    }

    return token;
  }

  Uri _uri(String path) => Uri.parse('$_baseUrl/$path');

  Map<String, dynamic> _decodeDocument(http.Response response) {
    _checkResponse(response, 'document operation');

    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid document response.');
    }

    return decoded;
  }

  void _checkResponse(http.Response response, String operation) {
    if (response.statusCode == 401) {
      throw Exception('Your session has expired. Please log in again.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Unable to $operation (HTTP ${response.statusCode}): '
        '${response.body}',
      );
    }
  }

  /// Fetches the authenticated lawyer's documents.
  /// If caseId is supplied, only documents belonging to that case are returned.
  Future<List<Map<String, dynamic>>> fetchDocuments({int? caseId}) async {
    final token = await _getAccessToken();

    final response = await http
        .get(
          _uri('documents/'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(ApiConfig.requestTimeout);

    _checkResponse(response, 'fetch documents');

    final decoded = jsonDecode(response.body);

    // Supports both ordinary DRF lists and paginated DRF responses.
    final List<dynamic> items;

    if (decoded is List) {
      items = decoded;
    } else if (decoded is Map<String, dynamic> && decoded['results'] is List) {
      items = decoded['results'] as List;
    } else {
      throw const FormatException('Invalid documents list response.');
    }

    final documents = items.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid document item.');
      }
      return item;
    }).toList();

    if (caseId == null) return documents;

    return documents.where((document) {
      final cases = document['cases'];

      if (cases is! List) return false;

      return cases.any(
        (id) => id.toString() == caseId.toString(),
      );
    }).toList();
  }

  /// Uploads a selected file to a case.
  Future<Map<String, dynamic>> uploadDocument({
    int? caseId,
    required PlatformFile file,
    required String title,
    String documentType = 'other',
    String description = '',
  }) async {
    final token = await _getAccessToken();

    final request = http.MultipartRequest('POST', _uri('documents/'));

    request.headers.addAll({
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    });

    request.fields.addAll({
      'title': title,
      'document_type': documentType,
      'description': description,
    });

    if (caseId != null) {
      request.fields['cases'] = caseId.toString();
    }

    if (file.path == null || file.path!.isEmpty) {
      throw Exception('Unable to read the selected file.');
    }

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        file.path!,
        filename: file.name,
      ),
    );

    final client = http.Client();

    try {
      final streamedResponse = await client
          .send(request)
          .timeout(ApiConfig.requestTimeout);

      final response = await http.Response.fromStream(streamedResponse)
          .timeout(ApiConfig.requestTimeout);

      return _decodeDocument(response);
    } finally {
      client.close();
    }
  }

  /// Replaces the document's linked cases with the selected case IDs.
Future<Map<String, dynamic>> updateDocumentCases({
  required int documentId,
  required List<int> caseIds,
}) async {
  final token = await _getAccessToken();

  final response = await http
      .patch(
        _uri('documents/$documentId/'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'cases': caseIds}),
      )
      .timeout(ApiConfig.requestTimeout);

  return _decodeDocument(response);
}

  /// Deletes a document from the backend.
  Future<void> deleteDocument(int documentId) async {
    final token = await _getAccessToken();

    final response = await http
        .delete(
          _uri('documents/$documentId/'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(ApiConfig.requestTimeout);

    _checkResponse(response, 'delete document');
  }

  /// Downloads a document and opens it using a compatible phone app.

Future<String> downloadAndOpenDocument(
  Map<String, dynamic> document,
) async {
  final token = await _getAccessToken();

  final documentId = document['id'];
  if (documentId == null) {
    throw Exception('Document ID is missing.');
  }

  final response = await http
      .get(
        _uri('documents/$documentId/download/'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': '*/*',
        },
      )
      .timeout(ApiConfig.requestTimeout);

  _checkResponse(response, 'download document');

  String fileName = document['file']?.toString().split('/').last ?? '';

  final disposition = response.headers['content-disposition'];
  final match = disposition == null
      ? null
      : RegExp(r'filename="?([^";]+)"?').firstMatch(disposition);

  if (match != null) {
    fileName = match.group(1)!;
  }

  if (fileName.isEmpty) {
    fileName = 'document_$documentId.pdf';
  }

  fileName = fileName.split(RegExp(r'[/\\]')).last;

  final directory = await getApplicationDocumentsDirectory();
  final savedFile = File('${directory.path}/$fileName');

  await savedFile.writeAsBytes(response.bodyBytes, flush: true);

  await OpenFilex.open(
    savedFile.path,
    type: 'application/pdf',
  );

  return savedFile.path;
}

Future<String?> downloadDocumentToDevice(
  Map<String, dynamic> document,
) async {
  final token = await _getAccessToken();

  final documentId = document['id'];
  if (documentId == null) {
    throw Exception('Document ID is missing.');
  }

  final response = await http
      .get(
        _uri('documents/$documentId/download/'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': '*/*',
        },
      )
      .timeout(ApiConfig.requestTimeout);

  _checkResponse(response, 'download document');

  String fileName = document['file']?.toString().split('/').last ?? '';

  final disposition = response.headers['content-disposition'];

  final match = disposition == null
      ? null
      : RegExp(r'filename="?([^";]+)"?').firstMatch(disposition);

  if (match != null) {
    fileName = match.group(1)!;
  }

  if (fileName.isEmpty) {
    fileName = 'document_$documentId.pdf';
  }

  fileName = fileName.split(RegExp(r'[/\\]')).last;

  final savedPath = await FilePicker.saveFile(
    dialogTitle: 'Save PDF',
    fileName: fileName,
    bytes: response.bodyBytes,
    mimeType: 'application/pdf',
  );

  return savedPath?.toString();
}

}
