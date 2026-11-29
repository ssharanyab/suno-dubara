import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _configuredBase = String.fromEnvironment('API_BASE_URL');

  Uri get _base => _configuredBase.isEmpty
      ? Uri.base.resolve('api/')
      : Uri.parse(_configuredBase);

  Future<Map<String, dynamic>> transcribe(Uint8List audio) async {
    final request = http.MultipartRequest('POST', _base.resolve('transcribe'))
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          audio,
          filename: 'conversation.wav',
          contentType: MediaType('audio', 'wav'),
        ),
      );
    return _decode(await _client.send(request).then(http.Response.fromStream));
  }

  Future<Map<String, dynamic>> extract(String transcript) =>
      _post('extract', {'transcript': transcript});

  Future<Map<String, dynamic>> answer(
    String transcript,
    String itemId,
    String answer,
  ) =>
      _post('answer', {
        'transcript': transcript,
        'item_id': itemId,
        'answer': answer,
      });

  Future<Map<String, dynamic>> correct(
    Map<String, dynamic> extraction,
    String itemId,
    String field,
    String? value,
  ) =>
      _post('correct', {
        'extraction': extraction,
        'item_id': itemId,
        'field': field,
        'value': value,
      });

  Future<Map<String, dynamic>> speech(String text, String language) =>
      _post('tts', {'text': text, 'language': language});

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await _client.post(
      _base.resolve(path),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    return _decode(response);
  }

  Map<String, dynamic> _decode(http.Response response) {
    final Map<String, dynamic> body;
    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } on FormatException {
      throw ApiException('The service returned an unreadable response. Retry.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(body['detail'] as String? ?? 'Request failed. Retry.');
    }
    return body;
  }
}

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
