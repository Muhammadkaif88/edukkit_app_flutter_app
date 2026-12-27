import 'package:flutter/material.dart';
import '../../widgets/hero_banner/hero_banner_section.dart';
import '../../models/hero_banner_model.dart';
import '../../../../services/api_service.dart';

/// HeroBannerCarousel loads active banners directly from Supabase.
class HeroBannerCarousel extends StatefulWidget {
  final List<HeroBannerModel>? banners;
  final double height;
  final bool showAdminTestControl;

  const HeroBannerCarousel({
    super.key,
    this.banners,
    this.height = 190.0,
    this.showAdminTestControl = false,
  });

  @override
  State<HeroBannerCarousel> createState() => _HeroBannerCarouselState();
}

class _HeroBannerCarouselState extends State<HeroBannerCarousel> {
  List<HeroBannerModel> _liveBanners = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    if (widget.banners != null && widget.banners!.isNotEmpty) {
      _liveBanners = widget.banners!;
      _isLoading = false;
    } else {
      _loadBannersFromApi();
    }
  }

  Future<void> _loadBannersFromApi() async {
    try {
      final banners = await ApiService().getBanners();
      if (mounted) {
        setState(() {
          _liveBanners = banners;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: const Color(0xFFE2E8F0).withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      );
    }

    if (_liveBanners.isEmpty) {
      return const SizedBox.shrink();
    }

    return HeroBannerSection(
      key: ValueKey(_liveBanners.map((b) => b.id).join('_')),
      banners: _liveBanners,
      height: widget.height,
    );
  }
}
