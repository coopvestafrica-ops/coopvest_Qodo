/**
 * Shared Authentication Service for Flutter
 * Handles authentication across the mobile app
 */

import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'api_client.dart';

class User {
  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final String? phone;
  final String role;
  final String status;
  final String? avatar;
  final DateTime createdAt;
  final DateTime updatedAt;

  User({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.phone,
    required this.role,
    required this.status,
    this.avatar,
    required this.createdAt,
    required this.updatedAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      phone: json['phone'],
      role: json['role'] ?? 'member',
      status: json['status'] ?? 'active',
      avatar: json['avatar'],
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
      updatedAt: DateTime.parse(json['updatedAt'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'phone': phone,
      'role': role,
      'status': status,
      'avatar': avatar,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  String get fullName => '$firstName $lastName';
}

class AuthTokens {
  final String accessToken;
  final String? refreshToken;
  final int expiresIn;

  AuthTokens({
    required this.accessToken,
    this.refreshToken,
    required this.expiresIn,
  });

  factory AuthTokens.fromJson(Map<String, dynamic> json) {
    return AuthTokens(
      accessToken: json['accessToken'] ?? '',
      refreshToken: json['refreshToken'],
      expiresIn: json['expiresIn'] ?? 3600,
    );
  }
}

class AuthResponse {
  final User user;
  final AuthTokens tokens;

  AuthResponse({
    required this.user,
    required this.tokens,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      user: User.fromJson(json['user']),
      tokens: AuthTokens.fromJson(json['tokens']),
    );
  }
}

class AuthService {
  static final AuthService _instance = AuthService._internal();
  final apiClient = ApiClient();
  User? _currentUser;

  factory AuthService() {
    return _instance;
  }

  AuthService._internal();

  /// Register new user
  Future<AuthResponse> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String? phone,
  }) async {
    try {
      final response = await apiClient.post<Map<String, dynamic>>(
        '/auth/register',
        body: {
          'email': email,
          'password': password,
          'firstName': firstName,
          'lastName': lastName,
          'phone': phone,
        },
        fromJsonT: (data) => data as Map<String, dynamic>,
      );

      if (response.success && response.data != null) {
        final authResponse = AuthResponse.fromJson(response.data!);
        await apiClient.setToken(authResponse.tokens.accessToken);
        if (authResponse.tokens.refreshToken != null) {
          await apiClient.setRefreshToken(authResponse.tokens.refreshToken);
        }
        _currentUser = authResponse.user;
        return authResponse;
      }

      throw Exception(response.message ?? 'Registration failed');
    } catch (e) {
      rethrow;
    }
  }

  /// Login user
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await apiClient.post<Map<String, dynamic>>(
        '/auth/login',
        body: {
          'email': email,
          'password': password,
        },
        fromJsonT: (data) => data as Map<String, dynamic>,
      );

      if (response.success && response.data != null) {
        final authResponse = AuthResponse.fromJson(response.data!);
        await apiClient.setToken(authResponse.tokens.accessToken);
        if (authResponse.tokens.refreshToken != null) {
          await apiClient.setRefreshToken(authResponse.tokens.refreshToken);
        }
        _currentUser = authResponse.user;
        return authResponse;
      }

      throw Exception(response.message ?? 'Login failed');
    } catch (e) {
      rethrow;
    }
  }

  /// Logout user
  Future<void> logout() async {
    try {
      await apiClient.post('/auth/logout');
    } catch (e) {
      print('Logout error: $e');
    } finally {
      await apiClient.clearAuth();
      _currentUser = null;
    }
  }

  /// Get current user
  Future<User> getCurrentUser() async {
    try {
      final response = await apiClient.get<Map<String, dynamic>>(
        '/auth/me',
        fromJsonT: (data) => data as Map<String, dynamic>,
      );

      if (response.success && response.data != null) {
        _currentUser = User.fromJson(response.data!);
        return _currentUser!;
      }

      throw Exception(response.message ?? 'Failed to get user');
    } catch (e) {
      rethrow;
    }
  }

  /// Update user profile
  Future<User> updateProfile({
    String? firstName,
    String? lastName,
    String? phone,
    String? avatar,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (firstName != null) body['firstName'] = firstName;
      if (lastName != null) body['lastName'] = lastName;
      if (phone != null) body['phone'] = phone;
      if (avatar != null) body['avatar'] = avatar;

      final response = await apiClient.put<Map<String, dynamic>>(
        '/auth/profile',
        body: body,
        fromJsonT: (data) => data as Map<String, dynamic>,
      );

      if (response.success && response.data != null) {
        _currentUser = User.fromJson(response.data!);
        return _currentUser!;
      }

      throw Exception(response.message ?? 'Failed to update profile');
    } catch (e) {
      rethrow;
    }
  }

  /// Change password
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final response = await apiClient.post(
        '/auth/change-password',
        body: {
          'oldPassword': oldPassword,
          'newPassword': newPassword,
        },
      );

      if (!response.success) {
        throw Exception(response.message ?? 'Failed to change password');
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Request password reset
  Future<void> requestPasswordReset(String email) async {
    try {
      final response = await apiClient.post(
        '/auth/forgot-password',
        body: {'email': email},
      );

      if (!response.success) {
        throw Exception(response.message ?? 'Failed to request password reset');
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Reset password with token
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    try {
      final response = await apiClient.post(
        '/auth/reset-password',
        body: {
          'token': token,
          'newPassword': newPassword,
        },
      );

      if (!response.success) {
        throw Exception(response.message ?? 'Failed to reset password');
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Verify email
  Future<void> verifyEmail(String token) async {
    try {
      final response = await apiClient.post(
        '/auth/verify-email',
        body: {'token': token},
      );

      if (!response.success) {
        throw Exception(response.message ?? 'Failed to verify email');
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Check if user is authenticated
  Future<bool> isAuthenticated() async {
    final token = await apiClient.getToken();
    return token != null;
  }

  /// Get current user (cached)
  User? get currentUser => _currentUser;

  /// Check if user has role
  bool hasRole(String role) {
    return _currentUser?.role == role;
  }

  /// Check if user is admin
  bool get isAdmin => _currentUser?.role == 'admin' || _currentUser?.role == 'super_admin';

  /// Check if user is super admin
  bool get isSuperAdmin => _currentUser?.role == 'super_admin';
}

// Singleton instance
final authService = AuthService();
