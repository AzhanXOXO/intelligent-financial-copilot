import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';

class ApiException implements Exception {
  const ApiException(this.message, [this.status]);
  final String message;
  final int? status;
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({
    http.Client? client,
    String baseUrl = ApiConfig.baseUrl,
    this.timeout = const Duration(seconds: 15),
  }) : _client = client ?? http.Client(),
       _base = _directoryUrl(baseUrl);

  // Treat the configured backend path as a directory even when an override
  // omits its trailing slash; Uri.resolve would otherwise discard that path.
  static Uri _directoryUrl(String value) {
    final uri = Uri.parse(value.trim());
    return uri.path.endsWith('/') ? uri : uri.replace(path: '${uri.path}/');
  }

  final http.Client _client;
  Uri _base;

  /// The API folder every request is resolved against. Can be changed at
  /// runtime when the laptop's IP address changes.
  String get baseUrl => _base.toString();
  set baseUrl(String value) => _base = _directoryUrl(value);
  final Duration timeout;
  String? token;
  Future<void> Function()? onUnauthorized;

  Future<dynamic> request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
    Map<String, String>? query,
    Duration? timeout,
  }) async {
    final requestToken = token;
    try {
      final request = http.Request(
        method,
        _base.resolve(path).replace(queryParameters: query),
      );
      request.headers.addAll({
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (requestToken != null) 'Authorization': 'Bearer $requestToken',
      });
      if (body != null) request.body = jsonEncode(body);
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout ?? this.timeout);
      if (response.statusCode == 401 &&
          requestToken != null &&
          token == requestToken) {
        await onUnauthorized?.call();
      }
      dynamic decoded;
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        throw const ApiException(
          'The server returned an invalid response. Check the API address.',
        );
      }
      if (decoded is! Map<String, dynamic> || decoded['success'] is! bool) {
        throw const ApiException('The server returned an invalid response.');
      }
      if (response.statusCode >= 400 || decoded['success'] != true) {
        throw ApiException(
          decoded['message'] is String
              ? decoded['message'] as String
              : 'Request failed',
          response.statusCode,
        );
      }
      return decoded['data'];
    } on TimeoutException {
      throw const ApiException(
        'The server took too long. Check Wi-Fi and try again.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Cannot reach the server. Connect to the same Wi-Fi as your laptop and check XAMPP.',
      );
    }
  }

  void close() => _client.close();
}
