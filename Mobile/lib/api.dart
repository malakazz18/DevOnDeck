import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'client_web.dart' if (dart.library.io) 'client_io.dart';

typedef Json = Map<String, dynamic>;

class ApiError implements Exception {
  final String message;
  final int? status;
  const ApiError(this.message, [this.status]);
  @override
  String toString() => message;
}

/// One in-memory Spring session per signed-in developer.
class Api {
  static const configured = String.fromEnvironment('API_BASE_URL');
  final String base;
  final _client = newClient();
  String? _session;
  void Function()? onExpired;

  Api({String? baseUrl})
    : base =
          (baseUrl ??
                  (configured.isNotEmpty
                      ? configured
                      : 'http://$serverHost:8080/api'))
              .replaceFirst(RegExp(r'/+$'), '');

  void close() {
    _session = null;
    onExpired = null;
    _client.close();
  }

  Future<dynamic> request(
    String path, {
    String method = 'GET',
    Json? data,
    Uint8List? pdf,
    String? filename,
    bool rawBytes = false,
  }) async {
    try {
      final csrf = method == 'GET'
          ? null
          : (await request('/auth/csrf'))['token'];
      final req = http.Request(method, Uri.parse('$base$path'));
      req.followRedirects = false;
      if (_session != null) req.headers['Cookie'] = 'JSESSIONID=$_session';
      if (csrf != null) req.headers['X-CSRF-TOKEN'] = csrf;
      if (pdf != null) {
        final boundary = 'DevOnDeck${DateTime.now().microsecondsSinceEpoch}';
        final name = (filename ?? 'resume.pdf').replaceAll(
          RegExp(r'[^a-zA-Z0-9 ._-]'),
          '_',
        );
        req.headers['Content-Type'] =
            'multipart/form-data; boundary=$boundary';
        final body = <int>[];
        body.addAll(
          utf8.encode(
            '--$boundary\r\nContent-Disposition: form-data; name="file"; filename="$name"\r\nContent-Type: application/pdf\r\n\r\n',
          ),
        );
        body.addAll(pdf);
        body.addAll(utf8.encode('\r\n--$boundary--\r\n'));
        req.bodyBytes = body;
      } else if (data != null) {
        req.headers['Content-Type'] = 'application/json';
        req.bodyBytes = utf8.encode(jsonEncode(data));
      }
      final response = await _client
          .send(req)
          .timeout(const Duration(seconds: 30));
      final cookie = RegExp(
        r'JSESSIONID=([^;,]*)',
      ).firstMatch(response.headers['set-cookie'] ?? '');
      if (cookie != null) {
        _session = cookie[1]!.isEmpty ? null : cookie[1];
      }
      final bytes = await response.stream
          .toBytes()
          .timeout(const Duration(seconds: 30));
      final code = response.statusCode;
      if (code == 401 && path != '/auth/signin') onExpired?.call();
      if (code < 200 || code >= 300) {
        throw ApiError(switch (code) {
          400 => 'Check the values and try again.',
          401 =>
            path == '/auth/signin'
                ? 'Incorrect email or password.'
                : 'Please sign in again.',
          403 => 'Access denied. Please sign in again.',
          404 => 'This item could not be found.',
          409 => 'This profile already exists. Refresh and try again.',
          413 => 'Choose a PDF smaller than 5 MB.',
          422 => 'Cannot read this PDF. Try a text-based, unlocked file.',
          _ => 'The server could not complete the request ($code).',
        }, code);
      }
      if (path == '/auth/logout') _session = null;
      if (rawBytes) return Uint8List.fromList(bytes);
      final text = utf8.decode(bytes);
      if (path == '/workspace/cv/text') return text;
      return text.isEmpty ? null : jsonDecode(text);
    } on http.ClientException {
      throw ApiError('Cannot reach $base. Check the backend and network.');
    } on TimeoutException {
      throw const ApiError('Connection timed out. Please try again.');
    } on FormatException {
      throw const ApiError('Unexpected response. Check the API address.');
    }
  }

  Future<Json?> profile() async {
    try {
      return await request('/profiles/me') as Json;
    } on ApiError catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
  }

  Future<List<Json>> list(String path) async =>
      (await request(path) as List).cast<Json>();

  Future<List<Json>> getRecruiterApplications() =>
      list('/recruiter/applications');

  Future<Json> getApplicationDetails(int id) async =>
      (await request('/recruiter/applications/$id')) as Json;

  Future<Json> updateApplicationStatus(int id, String status) async =>
      (await request(
        '/recruiter/applications/$id/status',
        method: 'PATCH',
        data: {'status': status},
      )) as Json;

  Future<Uint8List> downloadApplicationCV(int id) async =>
      (await request(
        '/recruiter/applications/$id/cv',
        rawBytes: true,
      )) as Uint8List;
}