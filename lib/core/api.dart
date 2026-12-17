import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'cache.dart';
import 'config.dart';

class ApiException implements Exception {
  final String message;
  final int? status;
  ApiException(this.message, [this.status]);
  @override
  String toString() => message;
}

/// Thin client for api/index.php on your website. Same database, same rules as the site.
class Api {
  Api._();
  static final Api instance = Api._();
  String? token;

  Uri _u(String route, [Map<String, String>? q]) =>
      Uri.parse(AppConfig.apiBase).replace(queryParameters: {'r': route, ...?q});

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
        if (token != null) 'X-Auth-Token': token!,
      };

  Future<Map<String, dynamic>> get(String route, {Map<String, String>? query}) =>
      _run(() => http.get(_u(route, query), headers: _headers));

  /// Shows the saved answer immediately (if any), then the fresh one. Only throws when
  /// there is nothing saved AND the network fails.
  Future<void> getCached(String route,
      {Map<String, String>? query, required void Function(Map<String, dynamic> data, bool fromCache) onData}) async {
    final key = JsonCache.keyFor(route, query);
    final cached = await JsonCache.read(key);
    if (cached != null) onData(cached, true);
    try {
      final fresh = await get(route, query: query);
      JsonCache.write(key, fresh);
      onData(fresh, false);
    } on ApiException {
      if (cached == null) rethrow;
    }
  }

  Future<Map<String, dynamic>> post(String route, [Map<String, dynamic>? body]) =>
      _run(() => http.post(_u(route), headers: _headers, body: jsonEncode(body ?? {})));

  Future<Map<String, dynamic>> _run(Future<http.Response> Function() call) async {
    try {
      final r = await call().timeout(const Duration(seconds: 25));
      dynamic j;
      try {
        j = jsonDecode(utf8.decode(r.bodyBytes));
      } catch (_) {
        throw ApiException('The server sent an unexpected response. Please try again.', r.statusCode);
      }
      if (j is! Map<String, dynamic>) throw ApiException('Unexpected server response.', r.statusCode);
      if (r.statusCode >= 400 || j['ok'] == false) {
        throw ApiException('${j['error'] ?? 'Something went wrong.'}', r.statusCode);
      }
      return j;
    } on SocketException {
      throw ApiException('No internet connection. Check your network and try again.');
    } on TimeoutException {
      throw ApiException('The request timed out. Please try again.');
    } on http.ClientException {
      throw ApiException('Could not reach the server. Please try again.');
    }
  }
}
