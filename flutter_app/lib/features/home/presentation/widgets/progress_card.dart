import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/core.dart';
import '../../../../shared/shared.dart';
import '../../../../screens/store/diy_kits_screen.dart';

/// Data Architecture for Admin Panel management of the FREE DIY Videos Promo Card
class FreeDiyCardModel {
  final String badgeText;
  final String title;
  final String subtitleLine1;
  final String subtitleLine2;
  final String mascotImagePath;
  final List<String> features;
  final String ctaText;
  final String targetRoute;
  final bool isActive;

  const FreeDiyCardModel({
    this.badgeText = 'FREE DIY VIDEOS',
    this.title = 'Free DIY Kit Videos',
    this.subtitleLine1 = 'Watch step-by-step DIY projects',
    this.subtitleLine2 = 'videos for free.',
    this.mascotImagePath = 'assets/mascot/diy_banner_mascot.png',
    this.features = const ['HD Videos', 'Circuits', 'Code', 'Community'],
    this.ctaText = 'Watch Now →',
    this.targetRoute = '/diy-videos',
    this.isActive = true,
  });

  factory FreeDiyCardModel.fromJson(Map<String, dynamic> json) {
    return FreeDiyCardModel(
      badgeText: json['badgeText'] ?? 'FREE DIY VIDEOS',
      title: json['title'] ?? 'Free DIY Kit Videos',
      subtitleLine1: json['subtitleLine1'] ?? 'Watch step-by-step DIY projects',
      subtitleLine2: json['subtitleLine2'] ?? 'videos for free.',
      mascotImagePath: json['mascotImagePath'] ?? 'assets/images/free_diy_mascot.png',
      features: (json['features'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
          const ['HD Videos', 'Circuits', 'Code', 'Community'],
      ctaText: json['ctaText'] ?? 'Watch Now →',
      targetRoute: json['targetRoute'] ?? '/diy-videos',
      isActive: json['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'badgeText': badgeText,
      'title': title,
      'subtitleLine1': subtitleLine1,
      'subtitleLine2': subtitleLine2,
      'mascotImagePath': mascotImagePath,
      'features': features,
      'ctaText': ctaText,
      'targetRoute': targetRoute,
      'isActive': isActive,
    };
  }
}

/// ProgressCard Component (FREE DIY Videos Promo Card)
/// Features explicit 2-line subtitle (Line 1: Watch step-by-step DIY projects, Line 2: videos for free.),
/// 2x2 feature grid (HD Videos, Circuits, Code, Community), and lowered Watch Now CTA.
class ProgressCard extends StatelessWidget {
  final FreeDiyCardModel? model;
  final VoidCallback? onCtaTap;

  const ProgressCard({
    super.key,
    this.model,
    this.onCtaTap,
  });

  void _handleCtaTap(BuildContext context, String route) {
    if (onCtaTap != null) {
      onCtaTap!();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const DiyKitsScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final promo = model ?? const FreeDiyCardModel();

    if (!promo.isActive) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenMarginHorizontal,
        vertical: AppSpacing.xs,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 1. MAIN COMPACT CARD CONTAINER
          AppCard(
            backgroundColor: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top Row: Badge (▶ FREE DIY VIDEOS)
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1976FF).withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.play_circle_fill_rounded,
                            color: Color(0xFF1976FF),
                            size: 13,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            promo.badgeText,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10.0,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF1976FF),
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Title & Explicit 2-Line Subtitle
                LayoutBuilder(
                  builder: (context, constraints) {
                    final textWidth = constraints.maxWidth * 0.64;
                    return SizedBox(
                      width: textWidth,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            promo.title,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: context.textPrimary,
                              letterSpacing: -0.3,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          // Line 1: Watch step-by-step DIY projects
                          Text(
                            promo.subtitleLine1,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: context.textSecondary,
                              height: 1.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          // Line 2: videos for free.
                          Text(
                            promo.subtitleLine2,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: context.textSecondary,
                              height: 1.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: 12),

                // Bottom Row: 2x2 Feature Grid (HD Videos, Circuits, Code, Community) + Lowered Watch Now CTA
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Features Left (Using Flexible & Wrap with Community chip included)
                    Flexible(
                      child: Wrap(
                        spacing: 5.0,
                        runSpacing: 5.0,
                        children: [
                          _buildMicroFeature(context, Icons.hd_rounded, 'HD Videos'),
                          _buildMicroFeature(context, Icons.schema_rounded, 'Circuits'),
                          _buildMicroFeature(context, Icons.code_rounded, 'Code'),
                          _buildMicroFeature(context, Icons.groups_rounded, 'Community'),
                        ],
                      ),
                    ),

                    const SizedBox(width: 6),

                    // Lowered, Actionable Watch Now Button aligned bottom right
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => _handleCtaTap(context, promo.targetRoute),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11.0,
                            vertical: 6.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1976FF),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF1976FF).withValues(alpha: 0.28),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                promo.ctaText,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 2. DIY MASCOT RIGHT OVERLAY
          Positioned(
            top: -16,
            right: -2,
            child: IgnorePointer(
              child: SizedBox(
                width: 120,
                height: 120,
                child: Image.asset(
                  promo.mascotImagePath,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Image.asset(
                      'assets/mascot/diy_banner_mascot.png',
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1976FF).withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.smart_toy_rounded,
                            color: Color(0xFF1976FF),
                            size: 38,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMicroFeature(BuildContext context, IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      decoration: BoxDecoration(
        color: context.surfaceSubtleBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: context.borderColor,
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 11,
            color: const Color(0xFF1976FF),
          ),
          const SizedBox(width: 3.5),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10.0,
              fontWeight: FontWeight.w600,
              color: context.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
