import 'package:flutter/material.dart';
import '../../core/app_config.dart';
import '../../models/app_feature_model.dart';
import '../../services/api_service.dart';
import 'coming_soon_overlay.dart';

/// Central Feature Guard Widget.
/// Checks dynamic backend feature status or falls back to AppConfig defaults.
class FeatureGuard extends StatefulWidget {
  final String featureKey;
  final String fallbackTitle;
  final String fallbackMessage;
  final Widget child;
  final VoidCallback? onExploreFreeCourses;

  const FeatureGuard({
    super.key,
    required this.featureKey,
    this.fallbackTitle = 'Coming Soon',
    this.fallbackMessage = 'This feature is launching soon. Stay tuned!',
    required this.child,
    this.onExploreFreeCourses,
  });

  @override
  State<FeatureGuard> createState() => _FeatureGuardState();
}

class _FeatureGuardState extends State<FeatureGuard> {
  static final Map<String, AppFeatureModel> _cachedFeatures = {};
  static bool _hasLoadedFromApi = false;

  @override
  void initState() {
    super.initState();
    if (!_hasLoadedFromApi) {
      _fetchFeatures();
    }
  }

  Future<void> _fetchFeatures() async {
    try {
      final api = ApiService();
      final features = await api.getAppFeatures();
      if (features.isNotEmpty && mounted) {
        setState(() {
          _cachedFeatures.addAll(features);
          _hasLoadedFromApi = true;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    // 1. Check dynamic backend feature if cached
    final feature = _cachedFeatures[widget.featureKey];

    if (feature != null) {
      if (feature.isLive) {
        return widget.child;
      }
      if (feature.isHidden) {
        return const SizedBox.shrink();
      }
      return ComingSoonOverlay(
        title: feature.title.isNotEmpty ? feature.title : widget.fallbackTitle,
        message: feature.message.isNotEmpty ? feature.message : widget.fallbackMessage,
        onExploreFreeCourses: widget.onExploreFreeCourses,
        child: widget.child,
      );
    }

    // 2. Fallback to AppConfig static freeOnlyMode
    if (AppConfig.freeOnlyMode) {
      if (widget.featureKey == 'store' ||
          widget.featureKey == 'paid_courses' ||
          widget.featureKey == 'wishlist' ||
          widget.featureKey == 'orders') {
        return ComingSoonOverlay(
          title: widget.fallbackTitle,
          message: widget.fallbackMessage,
          onExploreFreeCourses: widget.onExploreFreeCourses,
          child: widget.child,
        );
      }
    }

    return widget.child;
  }
}
