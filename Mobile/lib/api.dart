import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

typedef Json = Map<String, dynamic>;

class ApiError implements Exception {
  final String message;
  final int? status;
  const ApiError(this.message, [this.status]);
  @override
  String toString() => message;
}

/// One in-memory Spring session per signed-in user.
class Api {
  static const configured = String.fromEnvironment('API_BASE_URL');
  final String base;
  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  Cookie? _session;
  void Function()? onExpired;

  Api({String? baseUrl})
    : base =
          (baseUrl ??
                  (configured.isNotEmpty
                      ? configured
                      : 'http://${Platform.isAndroid ? '10.0.2.2' : '127.0.0.1'}:8080/api'))
              .replaceFirst(RegExp(r'/+$'), '');

  void close() {
    _session = null;
    onExpired = null;
    _client.close(force: true);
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
      final req = await _client.openUrl(method, Uri.parse('$base$path'));
      req.followRedirects = false;
      if (_session != null) req.cookies.add(_session!);
      if (csrf != null) req.headers.set('X-CSRF-TOKEN', csrf);
      if (pdf != null) {
        final boundary = 'DevOnDeck${DateTime.now().microsecondsSinceEpoch}';
        final name = (filename ?? 'resume.pdf').replaceAll(
          RegExp(r'[^a-zA-Z0-9 ._-]'),
          '_',
        );
        req.headers.set(
          'Content-Type',
          'multipart/form-data; boundary=$boundary',
        );
        req.add(
          utf8.encode(
            '--$boundary\r\nContent-Disposition: form-data; name="file"; filename="$name"\r\nContent-Type: application/pdf\r\n\r\n',
          ),
        );
        req.add(pdf);
        req.add(utf8.encode('\r\n--$boundary--\r\n'));
      } else if (data != null) {
        req.headers.contentType = ContentType.json;
        req.add(utf8.encode(jsonEncode(data)));
      }
      final response = await req.close().timeout(const Duration(seconds: 30));
      for (final cookie in response.cookies) {
        if (cookie.name == 'JSESSIONID') {
          _session = cookie.value.isEmpty ? null : cookie;
        }
      }
      final code = response.statusCode;
      if (code == 401) onExpired?.call();
      if (code < 200 || code >= 300) {
        await response.drain<void>().timeout(const Duration(seconds: 30));
        throw ApiError(switch (code) {
          400 => 'Check the values and try again.',
          401 => 'Your session has expired.',
          403 => 'Access denied.',
          404 => 'This item could not be found.',
          409 => 'This profile already exists. Refresh and try again.',
          413 => 'Choose a PDF smaller than 5 MB.',
          422 => 'Cannot read this PDF. Try a text-based, unlocked file.',
          _ => 'The server could not complete the request ($code).',
        }, code);
      }
      if (rawBytes) {
        final bytes = await response
            .fold<BytesBuilder>(BytesBuilder(copy: false), (buffer, chunk) {
              buffer.add(chunk);
              return buffer;
            })
            .timeout(const Duration(seconds: 30));
        return bytes.takeBytes();
      }
      final text = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 30));
      if (path == '/auth/logout') _session = null;
      if (path == '/workspace/cv/text') return text;
      return text.isEmpty ? null : jsonDecode(text);
    } on IOException {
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

  // DEV-13: recruiter application management.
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
