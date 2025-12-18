import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Feature Flag Service for managing feature flags from admin dashboard
class FeatureFlagService {
  final String baseUrl;
  final String? authToken;
  late SharedPreferences _prefs;
  static const String _cachePrefix = 'feature_flag_';
  static const int _cacheExpiration = 3600; // 1 hour in seconds

  FeatureFlagService({
    required this.baseUrl,
    this.authToken,
  });

  /// Initialize the service
  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  /// Update auth token (call after login)
  void setAuthToken(String token) {
    // Create new instance with updated token
    // This is handled by the provider
  }

  /// Check if a feature is enabled
  Future<bool> isFeatureEnabled(String featureName) async {
    try {
      final cached = _getCachedFeature(featureName);
      if (cached != null) {
        return cached['enabled'] ?? false;
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/features/$featureName/check'),
        headers: {
          'Authorization': 'Bearer $authToken',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _cacheFeature(featureName, data);
        return data['enabled'] ?? false;
      }
    } catch (e) {
      print('Error checking feature flag: $e');
      // Return cached value or false
      final cached = _getCachedFeature(featureName);
      return cached?['enabled'] ?? false;
    }
    return false;
  }

  /// Get feature configuration
  Future<Map<String, dynamic>> getFeatureConfig(String featureName) async {
    try {
      final cached = _getCachedFeature(featureName);
      if (cached != null && cached['config'] != null) {
        return Map<String, dynamic>.from(cached['config']);
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/features/$featureName/config'),
        headers: {
          'Authorization': 'Bearer $authToken',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final config = data['config'] ?? {};
        _cacheFeature(featureName, {'config': config});
        return Map<String, dynamic>.from(config);
      }
    } catch (e) {
      print('Error fetching feature config: $e');
    }
    return {};
  }

  /// Get all enabled features
  Future<List<String>> getEnabledFeatures() async {
    try {
      final cached = _prefs.getStringList('${_cachePrefix}enabled_features');
      if (cached != null) {
        final cachedAt = _prefs.getInt('${_cachePrefix}enabled_features_at');
        if (cachedAt != null) {
          final age = DateTime.now().millisecondsSinceEpoch - cachedAt;
          if (age < _cacheExpiration * 1000) {
            return cached;
          }
        }
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/features/enabled'),
        headers: {
          'Authorization': 'Bearer $authToken',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final features = data['features'] as List;
        final featureNames = features.map((f) => f['name'].toString()).toList();
        
        // Cache the list
        await _prefs.setStringList('${_cachePrefix}enabled_features', featureNames);
        await _prefs.setInt('${_cachePrefix}enabled_features_at', DateTime.now().millisecondsSinceEpoch);
        
        return featureNames;
      }
    } catch (e) {
      print('Error fetching enabled features: $e');
      // Return cached list if available
      return _prefs.getStringList('${_cachePrefix}enabled_features') ?? [];
    }
    return [];
  }

  /// Cache feature data
  void _cacheFeature(String featureName, Map<String, dynamic> data) {
    final cacheData = {
      ...data,
      'cached_at': DateTime.now().millisecondsSinceEpoch,
    };
    _prefs.setString(
      '$_cachePrefix$featureName',
      jsonEncode(cacheData),
    );
  }

  /// Get cached feature data
  Map<String, dynamic>? _getCachedFeature(String featureName) {
    final cached = _prefs.getString('$_cachePrefix$featureName');
    if (cached == null) return null;

    try {
      final data = jsonDecode(cached) as Map<String, dynamic>;
      final cachedAt = data['cached_at'] as int?;

      if (cachedAt != null) {
        final age = DateTime.now().millisecondsSinceEpoch - cachedAt;
        if (age > _cacheExpiration * 1000) {
          _prefs.remove('$_cachePrefix$featureName');
          return null;
        }
      }

      return data;
    } catch (e) {
      print('Error parsing cached feature: $e');
      return null;
    }
  }

  /// Clear cache for specific feature or all
  Future<void> clearCache({String? featureName}) async {
    if (featureName != null) {
      await _prefs.remove('$_cachePrefix$featureName');
    } else {
      final keys = _prefs.getKeys();
      for (final key in keys) {
        if (key.startsWith(_cachePrefix)) {
          await _prefs.remove(key);
        }
      }
    }
  }

  /// Refresh feature flags from server
  Future<void> refreshFeatures() async {
    await clearCache();
    await getEnabledFeatures();
  }
}
