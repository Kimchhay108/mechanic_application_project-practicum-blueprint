import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../core/config.dart';
import '../models/models.dart';

class ApiClient {
  static const String _tokenKey = 'motocare_jwt_token';
  final FlutterSecureStorage _secureStorage;
  final http.Client _http;
  void Function()? onUnauthorized;

  ApiClient({
    FlutterSecureStorage? secureStorage,
    http.Client? httpClient,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _http = httpClient ?? http.Client();

  Future<String?> getToken() => _secureStorage.read(key: _tokenKey);

  Future<void> saveToken(String token) =>
      _secureStorage.write(key: _tokenKey, value: token);

  Future<void> clearToken() => _secureStorage.delete(key: _tokenKey);

  Future<dynamic> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    final uri = Uri.parse('${AppConfig.apiBaseUrl}$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };

    if (auth) {
      final token = await getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    http.Response response;
    try {
      switch (method.toUpperCase()) {
        case 'GET':
          response = await _http
              .get(uri, headers: headers)
              .timeout(AppConfig.requestTimeout);
          break;
        case 'POST':
          response = await _http
              .post(uri, headers: headers, body: jsonEncode(body ?? {}))
              .timeout(AppConfig.requestTimeout);
          break;
        case 'PATCH':
          response = await _http
              .patch(uri, headers: headers, body: jsonEncode(body ?? {}))
              .timeout(AppConfig.requestTimeout);
          break;
        default:
          throw ApiException(
            statusCode: 500,
            code: 'CLIENT_ERROR',
            message: 'Unsupported HTTP method: $method',
          );
      }
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        code: 'TIMEOUT',
        message: 'Connection timed out. Please check your network.',
      );
    } on SocketException {
      throw const ApiException(
        statusCode: 0,
        code: 'NETWORK_ERROR',
        message: 'No internet connection. Please try again.',
      );
    }

    final decoded =
        response.body.isNotEmpty ? jsonDecode(response.body) : <String, dynamic>{};

    if (response.statusCode == 401 && !path.startsWith('/auth/')) {
      await clearToken();
      onUnauthorized?.call();
    }

    if (response.statusCode >= 400) {
      final errObj =
          (decoded is Map<String, dynamic> ? decoded['error'] : null)
              as Map<String, dynamic>?;
      throw ApiException(
        statusCode: response.statusCode,
        code: (errObj?['code'] as String?) ?? 'API_ERROR',
        message: (errObj?['message'] as String?) ??
            'Request failed (${response.statusCode})',
      );
    }

    return decoded;
  }
}
