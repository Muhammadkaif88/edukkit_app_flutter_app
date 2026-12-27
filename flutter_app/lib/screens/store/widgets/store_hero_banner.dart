import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../features/home/models/hero_banner_model.dart';
import '../data/store_data.dart';

/// Production Store Hero Banner Component
/// Uses the exact same scrolling banner method as the main Edukkit home page:
/// - 100% full background cover image
/// - Single admin-changeable CTA button
/// - Infinite one-direction smooth auto-scroll with swipe pause/resume
/// - Zero-flicker indicator dots
class StoreHeroBanner extends StatefulWidget {
  final List<HeroBannerModel>? banners;
  final double height;
  final bool enableAutoScroll;
  final bool showIndicator;
  final Function(HeroBannerModel banner)? onBannerTap;
  final ValueChanged<String>? onAction;

  const StoreHeroBanner({
    super.key,
    this.banners,
    this.height = 185.0,
    this.enableAutoScroll = true,
    this.showIndicator = true,
    this.onBannerTap,
    this.onAction,
  });

  @override
  State<StoreHeroBanner> createState() => _StoreHeroBannerState();
}

class _StoreHeroBannerState extends State<StoreHeroBanner> {
  late final PageController _pageController;
  Timer? _autoScrollTimer;
  Timer? _userSwipeResumeTimer;
  int _currentPage = 0;
  bool _isUserSwiping = false;

  List<HeroBannerModel> get _activeBanners {
    final list = widget.banners ?? kStoreHeroBanners;
    final active = list.where((b) => b.isScheduledActive).toList();
    active.sort((a, b) {
      final int priorityComp = b.priority.compareTo(a.priority);
      if (priorityComp != 0) return priorityComp;
      return a.displayOrder.compareTo(b.displayOrder);
    });
    return active.isEmpty ? kStoreHeroBanners : active;
  }

  @override
  void initState() {
    super.initState();
    final banners = _activeBanners;
    final int initialPage = banners.length > 1 ? 1000 * banners.length : 0;
    _currentPage = initialPage;
    _pageController = PageController(initialPage: initialPage);
    _startAutoScroll();
  }

  void _startAutoScroll() {
    if (!widget.enableAutoScroll) return;
    _autoScrollTimer?.cancel();

    final banners = _activeBanners;
    if (banners.length <= 1) return;

    final Duration duration = Duration(
      seconds: banners[_currentPage % banners.length].autoSlideDurationSeconds,
    );

    _autoScrollTimer = Timer.periodic(duration, (timer) {
      if (!mounted || _activeBanners.length <= 1 || _isUserSwiping) return;
      if (_pageController.hasClients) {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 550),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _onUserStartSwipe() {
    _isUserSwiping = true;
    _autoScrollTimer?.cancel();
    _userSwipeResumeTimer?.cancel();
  }

  void _onUserEndSwipe() {
    if (!_isUserSwiping) return;
    _isUserSwiping = false;
    _userSwipeResumeTimer?.cancel();
    _userSwipeResumeTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        _startAutoScroll();
      }
    });
  }

  void _handleBannerTap(HeroBannerModel banner) {
    if (widget.onBannerTap != null) {
      widget.onBannerTap!(banner);
    } else if (widget.onAction != null && banner.targetValue != null) {
      widget.onAction!(banner.targetValue!);
    }
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _userSwipeResumeTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banners = _activeBanners;
    final int realIndex = _currentPage % banners.length;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── 1. Infinite One-Direction PageView Container ──
        SizedBox(
          height: widget.height,
          child: NotificationListener<ScrollNotification>(
            onNotification: (ScrollNotification notification) {
              if (notification is ScrollStartNotification) {
                if (notification.dragDetails != null) {
                  _onUserStartSwipe();
                }
              } else if (notification is ScrollEndNotification) {
                _onUserEndSwipe();
              }
              return false;
            },
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() {
                  _currentPage = index;
                });
              },
              itemBuilder: (context, index) {
                final banner = banners[index % banners.length];
                return _buildBannerCard(banner);
              },
            ),
          ),
        ),

        if (widget.showIndicator && banners.length > 1) ...[
          const SizedBox(height: 10),
          // ── 2. Page Indicator Dots ──
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(banners.length, (idx) {
              final isSelected = idx == realIndex;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: isSelected ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF5B50EC)
                      : const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(10),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }

  Widget _buildBannerCard(HeroBannerModel banner) {
    // Admin button text truncation for safety
    String? buttonText = banner.buttonText;
    if (buttonText != null && buttonText.length > 20) {
      buttonText = '${buttonText.substring(0, 17)}...';
    }

    return GestureDetector(
      onTap: () => _handleBannerTap(banner),
      child: Container(
        height: widget.height,
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x12000000),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1. Full 100% Background Image Cover
              Positioned.fill(
                child: Image.asset(
                  banner.imagePath,
                  fit: BoxFit.cover,
                  alignment: banner.imageAlignment ?? Alignment.center,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: const Color(0xFF0F172A),
                    child: const Center(
                      child: Icon(
                        Icons.precision_manufacturing_rounded,
                        size: 64,
                        color: Color(0xFF5B50EC),
                      ),
                    ),
                  ),
                ),
              ),

              // 2. Smooth Dark Gradient Overlay for Typography Legibility
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xF20F172A), // 95% opacity dark on left
                        const Color(0xCC0F172A), // 80% opacity middle
                        const Color(0x550F172A), // 33% transition
                        const Color(0x000F172A), // 0% opacity on right for clear artwork
                      ],
                      stops: const [0.0, 0.45, 0.72, 1.0],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                  ),
                ),
              ),

              // 3. Text & Single Action Button Overlay (Admin Configurable)
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18.0,
                    vertical: 14.0,
                  ),
                  child: Row(
                    children: [
                      // Left Safe Content Column (62% width)
                      Expanded(
                        flex: 62,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Badge Pill (Rendered only if present)
                            if (banner.hasBadge)
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  height: 22,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF5B50EC),
                                    borderRadius: BorderRadius.circular(8),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.2),
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: Text(
                                      banner.badge!.toUpperCase(),
                                      style: GoogleFonts.plusJakartaSans(
                                        color: Colors.white,
                                        fontSize: 9.0,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.4,
                                        height: 1.0,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              )
                            else
                              const SizedBox.shrink(),

                            // Title & Subtitle
                            if (banner.hasTitle || banner.hasSubtitle)
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (banner.hasTitle)
                                      Text(
                                        banner.title!,
                                        style: GoogleFonts.plusJakartaSans(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w900,
                                          height: 1.15,
                                          letterSpacing: -0.3,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    if (banner.hasTitle && banner.hasSubtitle)
                                      const SizedBox(height: 4),
                                    if (banner.hasSubtitle)
                                      Text(
                                        banner.subtitle!,
                                        style: GoogleFonts.plusJakartaSans(
                                          color: Colors.white.withValues(alpha: 0.88),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          height: 1.25,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                  ],
                                ),
                              )
                            else
                              const SizedBox.shrink(),

                            // Single Item CTA Button (Admin Configurable)
                            if (banner.hasButtonText)
                              Material(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                elevation: 2,
                                shadowColor: const Color(0x33000000),
                                child: InkWell(
                                  onTap: () => _handleBannerTap(banner),
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    height: 34,
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            buttonText!,
                                            style: GoogleFonts.plusJakartaSans(
                                              color: const Color(0xFF0F172A),
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.arrow_forward_rounded,
                                          color: Color(0xFF0F172A),
                                          size: 13.5,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            else
                              const SizedBox.shrink(),
                          ],
                        ),
                      ),

                      // Right 38% Artwork Area
                      const Expanded(
                        flex: 38,
                        child: SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
