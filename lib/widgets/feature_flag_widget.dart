import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:coopvest/core/providers/feature_flag_provider.dart';

/// Widget that conditionally renders based on feature flag status
class FeatureFlagWidget extends ConsumerWidget {
  final String featureName;
  final Widget child;
  final Widget? fallback;
  final bool showLoading;

  const FeatureFlagWidget({
    Key? key,
    required this.featureName,
    required this.child,
    this.fallback,
    this.showLoading = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final featureAsync = ref.watch(featureEnabledProvider(featureName));

    return featureAsync.when(
      data: (enabled) {
        return enabled ? child : (fallback ?? const SizedBox.shrink());
      },
      loading: () {
        if (showLoading) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }
        return const SizedBox.shrink();
      },
      error: (error, stack) {
        print('Feature flag error for $featureName: $error');
        return fallback ?? const SizedBox.shrink();
      },
    );
  }
}

/// Widget that shows feature configuration
class FeatureConfigWidget extends ConsumerWidget {
  final String featureName;
  final Widget Function(Map<String, dynamic> config) builder;
  final Widget? fallback;

  const FeatureConfigWidget({
    Key? key,
    required this.featureName,
    required this.builder,
    this.fallback,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configAsync = ref.watch(featureConfigProvider(featureName));

    return configAsync.when(
      data: (config) {
        return builder(config);
      },
      loading: () => const SizedBox.shrink(),
      error: (error, stack) {
        print('Feature config error for $featureName: $error');
        return fallback ?? const SizedBox.shrink();
      },
    );
  }
}

/// Widget that shows all enabled features
class EnabledFeaturesWidget extends ConsumerWidget {
  final Widget Function(List<String> features) builder;
  final Widget? fallback;

  const EnabledFeaturesWidget({
    Key? key,
    required this.builder,
    this.fallback,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final featuresAsync = ref.watch(enabledFeaturesProvider);

    return featuresAsync.when(
      data: (features) {
        return builder(features);
      },
      loading: () => const SizedBox.shrink(),
      error: (error, stack) {
        print('Enabled features error: $error');
        return fallback ?? const SizedBox.shrink();
      },
    );
  }
}

/// Example usage:
/// 
/// FeatureFlagWidget(
///   featureName: 'new_payment_system',
///   child: NewPaymentWidget(),
///   fallback: OldPaymentWidget(),
/// )
///
/// FeatureConfigWidget(
///   featureName: 'new_payment_system',
///   builder: (config) {
///     return PaymentWidget(
///       timeout: config['timeout'] ?? 30000,
///       gateways: config['paymentGateways'] ?? [],
///     );
///   },
/// )
