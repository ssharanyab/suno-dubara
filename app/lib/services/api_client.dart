import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../models/extraction.dart';

class TranscriptionResult {
  const TranscriptionResult(this.transcript, this.language, this.sampleMode);
  final String transcript;
  final String language;
  final bool sampleMode;
}

class SpeechAudio {
  const SpeechAudio(this.base64, this.contentType);
  final String base64;
  final String contentType;
}

/// A retryable failure with a message that is safe to show to the user.
class AskAnswer {
  const AskAnswer({
    required this.found,
    required this.answer,
    required this.spokenAnswer,
    required this.sources,
    this.sampleMode = false,
    this.limitedMode = false,
  });

  final bool found;
  final String answer;
  final String spokenAnswer;

  /// (conversation id, exact phrase) pairs the answer is based on.
  final List<(int, String)> sources;
  final bool sampleMode;
  final bool limitedMode; // a word search, because no AI model answered
}

/// Result of reading a spoken reminder time: a local time, or what to ask next.
class ReminderTime {
  const ReminderTime({this.at, this.needs});
  final DateTime? at;
  final String? needs; // "time" or "period"
}

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _configuredBase = String.fromEnvironment('API_BASE_URL');

  Uri get _base => _configuredBase.isEmpty
      ? _defaultBase
      : Uri.parse(_configuredBase.endsWith('/')
          ? _configuredBase
          : '$_configuredBase/');

  /// Web: the same site. Mobile without --dart-define=API_BASE_URL: this computer's backend
  /// (the Android emulator reaches it as 10.0.2.2). Real phones need API_BASE_URL.
  static Uri get _defaultBase {
    if (kIsWeb) return Uri.base.resolve('/api/');
    return Uri.parse(defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8000/api/'
        : 'http://localhost:8000/api/');
  }

  Future<TranscriptionResult> transcribe(Uint8List wav) async {
    final request = http.MultipartRequest('POST', _base.resolve('transcribe'))
      ..files.add(http.MultipartFile.fromBytes(
        'file',
        wav,
        filename: 'conversation.wav',
        contentType: MediaType('audio', 'wav'),
      ));
    final body = await _send(() =>
        _client.send(request).then(http.Response.fromStream), timeout: 150);
    return TranscriptionResult(
      (body['transcript'] as String? ?? '').trim(),
      body['language'] as String? ?? 'en',
      body['sample_mode'] as bool? ?? false,
    );
  }

  Future<Extraction> extract(String transcript, {String? language}) async =>
      Extraction.fromJson(await _post('extract', {
        'transcript': transcript,
        if (language != null) 'language': language,
      }));

  Future<Extraction> answer({
    required String transcript,
    required Extraction extraction,
    required String itemId,
    required String answer,
  }) async =>
      Extraction.fromJson(await _post('answer', {
        'transcript': transcript,
        'item_id': itemId,
        'answer': answer,
        'extraction': extraction.toJson(),
      }));

  /// Returns (updated, undo).
  Future<(Extraction, Extraction)> correct({
    required Extraction extraction,
    required String itemId,
    required String field,
    required String? value,
  }) async {
    final body = await _post('correct', {
      'extraction': extraction.toJson(),
      'item_id': itemId,
      'field': field,
      'value': value,
    });
    return (
      Extraction.fromJson(body['extraction'] as Map<String, dynamic>),
      Extraction.fromJson(body['undo'] as Map<String, dynamic>),
    );
  }

  /// Ask your memory: answered only from the records sent (they stay on this device otherwise).
  Future<AskAnswer> ask({
    required String question,
    required String language,
    required List<Map<String, dynamic>> records,
  }) async {
    final body = await _post('ask', {'question': question, 'language': language, 'records': records});
    return AskAnswer(
      found: body['found'] as bool? ?? false,
      answer: body['answer'] as String? ?? '',
      spokenAnswer: body['spoken_answer'] as String? ?? '',
      sampleMode: body['sample_mode'] as bool? ?? false,
      limitedMode: body['limited_mode'] as bool? ?? false,
      sources: [
        for (final s in (body['sources'] as List?) ?? const [])
          ((s as Map<String, dynamic>)['record_id'] as int, s['phrase'] as String),
      ],
    );
  }

  Future<ReminderTime> reminderTime(String text, String language) async {
    final body = await _post('reminder-time', {'text': text, 'language': language});
    final at = body['at'] as String?;
    return ReminderTime(at: at == null ? null : DateTime.tryParse(at), needs: body['needs'] as String?);
  }

  /// Server speech, used only when the browser has no suitable voice.
  Future<SpeechAudio?> speech(String text, String language) async {
    final body = await _post('tts', {'text': text, 'language': language});
    final audio = body['audio_base64'] as String?;
    if (audio == null) return null;
    return SpeechAudio(audio, body['content_type'] as String? ?? 'audio/wav');
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) =>
      _send(() => _client.post(
            _base.resolve(path),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          ));

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() request, {
    int timeout = 90,
  }) async {
    final http.Response response;
    try {
      response = await request().timeout(Duration(seconds: timeout));
    } on TimeoutException {
      throw const ApiException(
          'The service took too long. Your words are kept — tap Try again.');
    } catch (_) {
      throw const ApiException(
          'Could not reach SunoDobara. Check your connection and tap Try again.');
    }
    Map<String, dynamic>? body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      body = null;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = body?['detail'];
      throw ApiException(detail is String
          ? detail
          : 'Something went wrong (${response.statusCode}). Tap Try again.');
    }
    if (body == null) {
      throw const ApiException('The service sent an unreadable reply. Tap Try again.');
    }
    return body;
  }
}
