import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:coopvest/core/services/feature_flag_service.dart';

/// Feature Flag Service Provider
final featureFlagServiceProvider = StateNotifierProvider<
    FeatureFlagServiceNotifier,
    FeatureFlagService>((ref) {
  return FeatureFlagServiceNotifier();
});

class FeatureFlagServiceNotifier extends StateNotifier<FeatureFlagService> {
  FeatureFlagServiceNotifier()
      : super(
          FeatureFlagService(
            baseUrl: 'http://localhost:8000', // Configure from env
            authToken: '',
          ),
        ) {
    _initialize();
  }

  Future<void> _initialize() async {
    await state.initialize();
  }

  void setAuthToken(String token) {
    state = FeatureFlagService(
      baseUrl: state.baseUrl,
      authToken: token,
    );
  }

  void setBaseUrl(String baseUrl) {
    state = FeatureFlagService(
      baseUrl: baseUrl,
      authToken: state.authToken,
    );
  }
}

/// Check if a feature is enabled
final featureEnabledProvider =
    FutureProvider.family<bool, String>((ref, featureName) async {
  final service = ref.watch(featureFlagServiceProvider);
  return service.isFeatureEnabled(featureName);
});

/// Get feature configuration
final featureConfigProvider = FutureProvider.family<Map<String, dynamic>, String>(
    (ref, featureName) async {
  final service = ref.watch(featureFlagServiceProvider);
  return service.getFeatureConfig(featureName);
});

/// Get all enabled features
final enabledFeaturesProvider =
    FutureProvider<List<String>>((ref) async {
  final service = ref.watch(featureFlagServiceProvider);
  return service.getEnabledFeatures();
});

/// Refresh features
final refreshFeaturesProvider = FutureProvider<void>((ref) async {
  final service = ref.watch(featureFlagServiceProvider);
  await service.refreshFeatures();
  // Invalidate the enabled features provider to trigger a refresh
  ref.invalidate(enabledFeaturesProvider);
});
