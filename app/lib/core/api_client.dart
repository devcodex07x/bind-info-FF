import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'events.dart';

/* ==========================================================================
   API client — the only place that talks to the Flask server.
   The website sends Origin automatically; a native client must send it
   itself, otherwise the origin guard (app.py::_origin_block) rejects it.
   ========================================================================== */

class ApiResult {
  final int status;
  final Map<String, dynamic> body;
  final int ms;
  final String? transport;

  ApiResult({
    required this.status,
    required this.body,
    required this.ms,
    this.transport,
  });

  bool get ok => status > 0 && status < 400 && body['ok'] != false;

  String get error {
    if (transport != null && transport!.isNotEmpty) return transport!;
    final e = body['error'];
    if (e != null && e.toString().trim().isNotEmpty) return e.toString();
    return 'HTTP $status';
  }

  bool get isOriginError =>
      status == 403 && error.toLowerCase().contains('origin');

  bool get isRateLimited => status == 429;

  bool get isDisabled =>
      status == 403 && error.toLowerCase().contains('disabled');

  bool get isMaintenance => status == 503;

  /// the runner uses this when a step has no endpoint (local step)
  static ApiResult local(Map<String, dynamic> values) => ApiResult(
        status: 200,
        body: <String, dynamic>{'ok': true, ...values},
        ms: 0,
      );
}

class ApiClient {
  ApiClient(this.base);

  /// normalised base url, no trailing slash ("" = not configured yet)
  String base;

  static const Duration timeout = Duration(seconds: 90);

  bool get configured => base.isNotEmpty;

  String get host {
    try {
      return Uri.parse(base).host;
    } catch (_) {
      return base;
    }
  }

  /// scheme://host[:port] — used as the Origin header
  String get origin {
    try {
      final u = Uri.parse(base);
      if (!u.hasScheme || u.host.isEmpty) return '';
      return '${u.scheme}://${u.host}${u.hasPort ? ':${u.port}' : ''}';
    } catch (_) {
      return '';
    }
  }

  String get prettyBase => base.isEmpty ? 'not configured' : base;

  Future<ApiResult> post(
    String path, {
    Map<String, dynamic>? body,
    String? tag,
  }) async {
    var r = await _send('POST', path, body: body, withOrigin: true);
    if (r.isOriginError) {
      // the origin we sent did not match what the proxy reports — retry
      // without it (same-origin and open modes accept plain clients).
      r = await _send('POST', path, body: body, withOrigin: false);
    }
    if (tag != null) _report(tag, path, r);
    return r;
  }

  /// health probe — always exempt from the origin guard
  Future<ApiResult> ping() => _send('GET', '/api/ping', withOrigin: false);

  /// live control channel: branding, lock state, disabled tools, updates
  Future<ApiResult> getConfig() =>
      _send('GET', '/api/app-config', withOrigin: true);

  Future<ApiResult> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    required bool withOrigin,
  }) async {
    final sw = Stopwatch()..start();
    Uri uri;
    try {
      uri = Uri.parse(base + path);
      if (!uri.hasScheme) throw const FormatException('no scheme');
    } catch (_) {
      return ApiResult(
        status: 0,
        body: const <String, dynamic>{},
        ms: 0,
        transport:
            'No server configured — open the menu → Server & connection',
      );
    }

    final headers = <String, String>{
      'Accept': 'application/json',
      'Cache-Control': 'no-cache',
      if (withOrigin && origin.isNotEmpty) 'Origin': origin,
    };

    try {
      final http.Response res;
      if (method == 'GET') {
        res = await http.get(uri, headers: headers).timeout(timeout);
      } else {
        res = await http
            .post(
              uri,
              headers: {...headers, 'Content-Type': 'application/json'},
              body: jsonEncode(body ?? const <String, dynamic>{}),
            )
            .timeout(timeout);
      }
      sw.stop();

      Map<String, dynamic> data;
      try {
        final decoded = jsonDecode(res.body);
        data = decoded is Map<String, dynamic>
            ? decoded
            : <String, dynamic>{'ok': false, 'error': 'Unrecognized response'};
      } catch (_) {
        data = <String, dynamic>{
          'ok': false,
          'error': 'Unrecognized response (HTTP ${res.statusCode})',
        };
      }
      if (res.statusCode >= 400 && data['error'] == null) {
        data['error'] = 'HTTP ${res.statusCode}';
      }
      return ApiResult(
        status: res.statusCode,
        body: data,
        ms: sw.elapsedMilliseconds,
      );
    } on TimeoutException {
      return ApiResult(
        status: 0,
        body: const <String, dynamic>{},
        ms: sw.elapsedMilliseconds,
        transport: 'Request timed out — the server is taking too long',
      );
    } on SocketException {
      return ApiResult(
        status: 0,
        body: const <String, dynamic>{},
        ms: sw.elapsedMilliseconds,
        transport: 'Network error — could not reach the server',
      );
    } on http.ClientException catch (e) {
      return ApiResult(
        status: 0,
        body: const <String, dynamic>{},
        ms: sw.elapsedMilliseconds,
        transport: 'Network error — ${e.message}',
      );
    } catch (e) {
      return ApiResult(
        status: 0,
        body: const <String, dynamic>{},
        ms: sw.elapsedMilliseconds,
        transport: 'Network error — $e',
      );
    }
  }

  void _report(String tag, String path, ApiResult r) {
    final short = path.replaceFirst('/api/', '');
    AppEvents.add(
      r.ok ? 'ok' : 'err',
      tag,
      r.ok
          ? '$short · completed in ${r.ms} ms'
          : '$short · ${r.error}',
      ms: r.ms,
    );
  }
}
