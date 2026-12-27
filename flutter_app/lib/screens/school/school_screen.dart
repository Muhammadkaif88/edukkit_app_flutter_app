import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/core.dart';

/// Edukkit School "Coming Soon" Landing Screen
/// A clean, premium customer-facing landing page matching the reference design.
class SchoolScreen extends StatelessWidget {
  const SchoolScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.scaffoldBg,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 1. Top Header ─────────────────────────────────────────────
              _buildHeader(context),

              const SizedBox(height: 16),

              // ── 2. Large Premium Hero Card ────────────────────────────────
              _buildMainHeroCard(context),

              const SizedBox(height: 16),

              // ── 3. "Be the first to know" Notification Card ───────────────
              _buildNotificationCard(context),
            ],
          ),
        ),
      ),
    );
  }

  /// Top Header with Graduation Cap Icon, Title and Subtitle
  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: context.isDarkMode ? context.surfaceSubtleBg : const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.school_rounded,
              color: Color(0xFF5B50EC),
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Edukkit School',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Something exciting is coming soon 🚀',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Large Premium Hero Card with 3D Illustration, Titles, Description, 4 Chips & CTA
  Widget _buildMainHeroCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: context.borderColor,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: context.isDarkMode ? const Color(0x28000000) : const Color(0x0A000000),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          const BoxShadow(
            color: Color(0x065B50EC),
            blurRadius: 12,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── 3D School & Robotics Hero Illustration ──
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: context.surfaceSubtleBg,
              ),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Image.asset(
                  'assets/images/courses/school_coming_soon_hero_3d.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Image.asset(
                    'assets/images/courses/junior_automation.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // ── Headings ──
          Text(
            'Edukkit School',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              color: context.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Coming Soon!',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF5B50EC),
              letterSpacing: -0.5,
            ),
          ),

          const SizedBox(height: 8),

          // ── Accent Underline Indicator ──
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 28,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF5B50EC),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(width: 4),
              Container(
                width: 5,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF5B50EC),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // ── Supporting Description Text ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              "We're preparing exciting hands-on STEM learning programs for schools, teachers and students.",
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: context.textSecondary,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Stay tuned for an amazing learning experience.',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: context.textSecondary,
            ),
          ),

          const SizedBox(height: 20),

          // ── Four Feature Chips (2x2 Grid) ──
          Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildPillChip(
                      context: context,
                      label: 'STEM Learning',
                      icon: Icons.science_rounded,
                      color: const Color(0xFF7C3AED),
                      bgColor: context.isDarkMode ? context.surfaceSubtleBg : const Color(0xFFF3F0FF),
                      borderColor: context.isDarkMode ? context.borderColor : const Color(0xFFDDD6FE),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildPillChip(
                      context: context,
                      label: 'Robotics',
                      icon: Icons.smart_toy_rounded,
                      color: const Color(0xFF9333EA),
                      bgColor: context.isDarkMode ? context.surfaceSubtleBg : const Color(0xFFFAF5FF),
                      borderColor: context.isDarkMode ? context.borderColor : const Color(0xFFF3E8FF),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildPillChip(
                      context: context,
                      label: 'School Labs',
                      icon: Icons.apartment_rounded,
                      color: const Color(0xFF0284C7),
                      bgColor: context.isDarkMode ? context.surfaceSubtleBg : const Color(0xFFF0F9FF),
                      borderColor: context.isDarkMode ? context.borderColor : const Color(0xFFBAE6FD),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildPillChip(
                      context: context,
                      label: 'Teacher Support',
                      icon: Icons.groups_rounded,
                      color: const Color(0xFF059669),
                      bgColor: context.isDarkMode ? context.surfaceSubtleBg : const Color(0xFFECFDF5),
                      borderColor: context.isDarkMode ? context.borderColor : const Color(0xFFA7F3D0),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 22),

          // ── Primary CTA: "Stay Tuned" Button ──
          Material(
            color: const Color(0xFF5B50EC),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Thank you for your interest! We\'ll keep you updated. 🚀',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: const Color(0xFF5B50EC),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x335B50EC),
                      blurRadius: 14,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.notifications_none_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Stay Tuned',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Reusable Pastel Feature Pill Chip
  Widget _buildPillChip({
    required BuildContext context,
    required String label,
    required IconData icon,
    required Color color,
    required Color bgColor,
    required Color borderColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor,
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Bottom "Be the first to know" Notification Card
  Widget _buildNotificationCard(BuildContext context) {
    final isDark = context.isDarkMode;
    return Material(
      color: isDark ? context.cardBg : const Color(0xFFF5F3FF),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'You\'ll be notified as soon as Edukkit School launches! 🚀',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w600,
                ),
              ),
              behavior: SnackBarBehavior.floating,
              backgroundColor: const Color(0xFF5B50EC),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? context.borderColor : const Color(0xFFEDE9FE),
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: isDark ? context.surfaceSubtleBg : const Color(0xFFEDE9FE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.mail_rounded,
                  color: Color(0xFF5B50EC),
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Be the first to know',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: context.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Get notified when Edukkit School launches.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF5B50EC),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
