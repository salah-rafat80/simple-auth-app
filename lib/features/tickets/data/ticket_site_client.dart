import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Minimal session HTTP client for the internal ticketing site:
/// manual cookie jar (cookie names are not assumed), manual redirect
/// handling so POST logins keep their session cookies.
class TicketSiteClient {
  TicketSiteClient({http.Client? client}) : _client = client ?? http.Client();

  static final Uri base = Uri.parse('http://192.168.21.231/ticketing/');

  final http.Client _client;
  final Map<String, String> _cookies = {};

  bool get hasSession => _cookies.isNotEmpty;

  void clearSession() => _cookies.clear();

  Uri page(String name) => base.resolve(name);

  Future<({Uri url, String body})> get(Uri url) => _send('GET', url);

  Future<({Uri url, String body})> submit(
    Uri url, {
    required String method,
    required Map<String, String> fields,
  }) {
    if (method.toLowerCase() == 'get') {
      return _send(
        'GET',
        url.replace(queryParameters: {...url.queryParameters, ...fields}),
      );
    }
    return _send('POST', url, fields: fields);
  }

  Future<({Uri url, String body})> _send(
    String method,
    Uri url, {
    Map<String, String>? fields,
    int redirects = 0,
  }) async {
    final request = http.Request(method, url)
      ..followRedirects = false
      ..headers['User-Agent'] = 'IT-Tickets-App/1.0'
      ..headers['Accept'] = 'text/html';
    if (_cookies.isNotEmpty) {
      request.headers['Cookie'] = _cookies.entries
          .map((e) => '${e.key}=${e.value}')
          .join('; ');
    }
    if (fields != null) {
      request.headers['Content-Type'] = 'application/x-www-form-urlencoded';
      request.bodyFields = fields;
    }

    final streamed = await _client
        .send(request)
        .timeout(const Duration(seconds: 15));
    _storeCookies(streamed.headersSplitValues['set-cookie']);
    final bytes = await streamed.stream.toBytes();
    final body = utf8.decode(bytes, allowMalformed: true);

    final status = streamed.statusCode;
    final location = streamed.headers['location'];
    if (status >= 300 && status < 400 && location != null) {
      if (redirects >= 5) return (url: url, body: body);
      final next = url.resolve(location);
      // 303 always becomes GET; 301/302 do too for form posts in
      // practice (this is what browsers do with PHP login forms).
      if (status == 307 || status == 308) {
        return _send(method, next, fields: fields, redirects: redirects + 1);
      }
      return _send('GET', next, redirects: redirects + 1);
    }
    return (url: url, body: body);
  }

  void _storeCookies(List<String>? setCookieHeaders) {
    if (setCookieHeaders == null) return;
    for (final header in setCookieHeaders) {
      final pair = header.split(';').first.trim();
      final eq = pair.indexOf('=');
      if (eq <= 0) continue;
      final name = pair.substring(0, eq).trim();
      final value = pair.substring(eq + 1).trim();
      if (value.isEmpty || value == 'deleted') {
        _cookies.remove(name);
      } else {
        _cookies[name] = value;
      }
    }
  }
}
