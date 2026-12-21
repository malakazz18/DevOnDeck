import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'client_web.dart' if (dart.library.io) 'client_io.dart';

typedef Json = Map<String, dynamic>;

const cvLimitMb = 10;
const cvLimitBytes = cvLimitMb * 1024 * 1024;

class ApiError implements Exception {
  final String message;
  final int? status;
  const ApiError(this.message, [this.status]);

  factory ApiError.fromResponse(int status, String path, String body) {
    if (status == 401) {
      return ApiError(
        path == '/auth/signin'
            ? 'Incorrect email or password.'
            : 'Please sign in again.',
        status,
      );
    }
    if (status >= 400 && status < 500 && body.isNotEmpty) {
      // Spring may send a ProblemDetail, a message, or only a status.
      try {
        final payload = jsonDecode(body);
        if (payload is Map) {
          for (final key in ['detail', 'message']) {
            final value = payload[key];
            if (value is! String) continue;
            final text = value.trim();
            if (text.isNotEmpty &&
                text.length <= 300 &&
                !text.contains('\n') &&
                !text.startsWith('<') &&
                !const {
                  'No message available',
                  'Conflict',
                  'Not Found',
                  'Bad Request',
                }.contains(text)) {
              return ApiError(text, status);
            }
          }
        }
      } on FormatException {
        // Ignore HTML or malformed error pages and keep the HTTP status.
      }
    }

    final message = switch (status) {
      400 when path == '/applications' =>
        'Add your CV in "My CV" before applying.',
      400 => 'Check the values and try again.',
      403 => 'Your account does not have permission to do this.',
      404 when path == '/applications' => 'This job is no longer available.',
      404 when path.startsWith('/recruiter/applications/') =>
        path.endsWith('/cv')
            ? 'No CV is available for this application.'
            : 'Application not found.',
      404 when path.startsWith('/profiles/') => 'Profile not found.',
      404 when path.startsWith('/offers/') => 'Offer not found.',
      404 => 'This item could not be found.',
      409 when path == '/applications' => 'You already applied to this job.',
      409 when path == '/profiles/me' =>
        'This profile already exists. Refresh and try again.',
      409 when path.startsWith('/auth/register/') =>
        'An account with these details already exists.',
      409 => 'This change conflicts with existing data. Refresh and try again.',
      413 when path.startsWith('/workspace/cv') =>
        'Choose a PDF up to $cvLimitMb MB.',
      413 => 'The upload is too large.',
      422 when path.startsWith('/workspace/cv') =>
        'Cannot read this PDF. Try a text-based, unlocked file.',
      422 => 'Check the submitted details and try again.',
      _ => 'The server could not complete the request ($status).',
    };
    return ApiError(message, status);
  }

  @override
  String toString() => message;
}

/// One in-memory Spring session per signed-in account.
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
        throw ApiError.fromResponse(
          code,
          path,
          utf8.decode(bytes, allowMalformed: true),
        );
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