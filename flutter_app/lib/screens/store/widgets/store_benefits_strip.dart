import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/core.dart';

/// Clean Store Trust & Benefits Strip
class StoreBenefitsStrip extends StatelessWidget {
  const StoreBenefitsStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: context.borderColor,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x28000000) : const Color(0x04000000),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            _buildBenefitItem(
              context: context,
              icon: Icons.verified_user_outlined,
              title: 'Quality Assured',
              subtitle: 'Tested & Trusted\nProducts',
              color: const Color(0xFF5B50EC),
              bgColor: isDark ? context.surfaceSubtleBg : const Color(0xFFEEF2FF),
            ),
            _buildDivider(context),
            _buildBenefitItem(
              context: context,
              icon: Icons.local_shipping_outlined,
              title: 'Fast Shipping',
              subtitle: 'Across India\nwith Care',
              color: const Color(0xFF0284C7),
              bgColor: isDark ? context.surfaceSubtleBg : const Color(0xFFE0F2FE),
            ),
            _buildDivider(context),
            _buildBenefitItem(
              context: context,
              icon: Icons.currency_rupee_rounded,
              title: 'Affordable Prices',
              subtitle: 'Best Value for\nMakers',
              color: const Color(0xFF7C3AED),
              bgColor: isDark ? context.surfaceSubtleBg : const Color(0xFFF5F3FF),
            ),
            _buildDivider(context),
            _buildBenefitItem(
              context: context,
              icon: Icons.headset_mic_outlined,
              title: 'Support',
              subtitle: 'We\'re here to\nhelp you',
              color: const Color(0xFF059669),
              bgColor: isDark ? context.surfaceSubtleBg : const Color(0xFFECFDF5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      width: 1,
      height: 36,
      color: context.borderColor,
    );
  }

  Widget _buildBenefitItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required Color bgColor,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: bgColor,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              subtitle,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: context.textSecondary,
                height: 1.2,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

