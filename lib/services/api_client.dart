/**
 * Shared HTTP Client Service for Flutter
 * Handles all API communication with the backend
 */

import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiResponse<T> {
  final bool success;
  final T? data;
  final String? message;
  final Map<String, dynamic>? errors;
  final String? code;

  ApiResponse({
    required this.success,
    this.data,
    this.message,
    this.errors,
    this.code,
  });

  factory ApiResponse.fromJson(Map<String, dynamic> json, T Function(dynamic)? fromJsonT) {
    return ApiResponse(
      success: json['success'] ?? false,
      data: json['data'] != null && fromJsonT != null ? fromJsonT(json['data']) : null,
      message: json['message'],
      errors: json['errors'],
      code: json['code'],
    );
  }
}

class ApiErrorResponse {
  final bool success = false;
  final String message;
  final Map<String, dynamic>? errors;
  final String? code;
  final int statusCode;

  ApiErrorResponse({
    required this.message,
    this.errors,
    this.code,
    required this.statusCode,
  });

  @override
  String toString() => 'ApiError: $message (Code: $code, Status: $statusCode)';
}

class ApiClient {
  static const String _tokenKey = 'coopvest_access_token';
  static const String _refreshTokenKey = 'coopvest_refresh_token';

  final String baseUrl;
  final FlutterSecureStorage _secureStorage;
  String? _token;

  ApiClient({
    String? baseUrl,
    FlutterSecureStorage? secureStorage,
  })  : baseUrl = baseUrl ?? 'http://localhost:8000/api/v1',
        _secureStorage = secureStorage ?? const FlutterSecureStorage();

  /// Set authentication token
  Future<void> setToken(String? token) async {
    _token = token;
    if (token != null) {
      await _secureStorage.write(key: _tokenKey, value: token);
    } else {
      await _secureStorage.delete(key: _tokenKey);
    }
  }

  /// Get authentication token
  Future<String?> getToken() async {
    _token ??= await _secureStorage.read(key: _tokenKey);
    return _token;
  }

  /// Get refresh token
  Future<String?> getRefreshToken() async {
    return await _secureStorage.read(key: _refreshTokenKey);
  }

  /// Set refresh token
  Future<void> setRefreshToken(String? token) async {
    if (token != null) {
      await _secureStorage.write(key: _refreshTokenKey, value: token);
    } else {
      await _secureStorage.delete(key: _refreshTokenKey);
    }
  }

  /// Build headers
  Future<Map<String, String>> _buildHeaders({
    bool includeAuth = true,
    String contentType = 'application/json',
  }) async {
    final headers = <String, String>{
      'Content-Type': contentType,
      'Accept': 'application/json',
    };

    if (includeAuth) {
      final token = await getToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  /// Handle response
  ApiResponse<T> _handleResponse<T>(
    http.Response response,
    T Function(dynamic)? fromJsonT,
  ) {
    try {
      final json = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return ApiResponse.fromJson(json, fromJsonT);
      } else {
        throw ApiErrorResponse(
          message: json['message'] ?? 'An error occurred',
          errors: json['errors'],
          code: json['code'],
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      if (e is ApiErrorResponse) rethrow;
      throw ApiErrorResponse(
        message: 'Failed to parse response',
        statusCode: response.statusCode,
      );
    }
  }

  /// GET request
  Future<ApiResponse<T>> get<T>(
    String endpoint, {
    T Function(dynamic)? fromJsonT,
    Map<String, String>? queryParams,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final uriWithParams = queryParams != null
          ? uri.replace(queryParameters: queryParams)
          : uri;

      final headers = await _buildHeaders();
      final response = await http.get(uriWithParams, headers: headers);

      return _handleResponse(response, fromJsonT);
    } catch (e) {
      rethrow;
    }
  }

  /// POST request
  Future<ApiResponse<T>> post<T>(
    String endpoint, {
    dynamic body,
    T Function(dynamic)? fromJsonT,
  }) async {
    try {
      final headers = await _buildHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      );

      return _handleResponse(response, fromJsonT);
    } catch (e) {
      rethrow;
    }
  }

  /// PUT request
  Future<ApiResponse<T>> put<T>(
    String endpoint, {
    dynamic body,
    T Function(dynamic)? fromJsonT,
  }) async {
    try {
      final headers = await _buildHeaders();
      final response = await http.put(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      );

      return _handleResponse(response, fromJsonT);
    } catch (e) {
      rethrow;
    }
  }

  /// PATCH request
  Future<ApiResponse<T>> patch<T>(
    String endpoint, {
    dynamic body,
    T Function(dynamic)? fromJsonT,
  }) async {
    try {
      final headers = await _buildHeaders();
      final response = await http.patch(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      );

      return _handleResponse(response, fromJsonT);
    } catch (e) {
      rethrow;
    }
  }

  /// DELETE request
  Future<ApiResponse<T>> delete<T>(
    String endpoint, {
    T Function(dynamic)? fromJsonT,
  }) async {
    try {
      final headers = await _buildHeaders();
      final response = await http.delete(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
      );

      return _handleResponse(response, fromJsonT);
    } catch (e) {
      rethrow;
    }
  }

  /// Upload file
  Future<ApiResponse<T>> uploadFile<T>(
    String endpoint, {
    required String filePath,
    required String fieldName,
    Map<String, String>? additionalFields,
    T Function(dynamic)? fromJsonT,
  }) async {
    try {
      final token = await getToken();
      final request = http.MultipartRequest('POST', Uri.parse('$baseUrl$endpoint'));

      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      request.files.add(await http.MultipartFile.fromPath(fieldName, filePath));

      if (additionalFields != null) {
        request.fields.addAll(additionalFields);
      }

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();
      final responseData = http.Response(responseBody, response.statusCode);

      return _handleResponse(responseData, fromJsonT);
    } catch (e) {
      rethrow;
    }
  }

  /// Clear authentication
  Future<void> clearAuth() async {
    _token = null;
    await _secureStorage.delete(key: _tokenKey);
    await _secureStorage.delete(key: _refreshTokenKey);
  }
}

// Singleton instance
final apiClient = ApiClient();
