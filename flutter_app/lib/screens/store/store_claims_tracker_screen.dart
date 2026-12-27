import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/core.dart';
import 'controllers/store_controller.dart';
import 'models/store_models.dart';
import 'store_report_damage_screen.dart';

/// Screen to track all submitted Damaged Item reports and claims
class StoreClaimsTrackerScreen extends StatelessWidget {
  const StoreClaimsTrackerScreen({super.key});

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return AnimatedBuilder(
      animation: StoreController.instance,
      builder: (context, _) {
        final claims = StoreController.instance.damageClaims;
        final policy = StoreController.instance.policyConfig;

        return Scaffold(
          backgroundColor: context.scaffoldBg,
          appBar: AppBar(
            backgroundColor: context.surfaceBg,
            elevation: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: context.buttonIconColor,
                size: 18,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              'Damage Claims Status',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
                letterSpacing: -0.2,
              ),
            ),
          ),
          body: claims.isEmpty
              ? _buildEmptyState(context)
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                  itemCount: claims.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    final claim = claims[index];
                    return _buildClaimCard(context, claim, policy);
                  },
                ),
          bottomNavigationBar: claims.isNotEmpty
              ? Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  decoration: BoxDecoration(
                    color: context.surfaceBg,
                    border: Border(top: BorderSide(color: context.borderColor)),
                    boxShadow: [
                      BoxShadow(
                        color: isDark ? const Color(0x33000000) : Colors.black.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const StoreReportDamageScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                    label: Text(
                      'Report Another Damaged Item',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5B50EC),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final isDark = context.isDarkMode;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: isDark ? context.surfaceSubtleBg : const Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.assignment_turned_in_outlined,
                color: context.textSecondary,
                size: 36,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No Damage Claims',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'You have not submitted any damaged item reports. If you received a damaged parcel, you can file a report with your unboxing video.',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                color: context.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const StoreReportDamageScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.report_problem_outlined, size: 16),
              label: Text(
                'Report a Damaged Item',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5B50EC),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClaimCard(
    BuildContext context,
    StoreDamageClaim claim,
    StorePolicyConfig policy,
  ) {
    final isDark = context.isDarkMode;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x28000000) : const Color(0x04000000),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Claim ID & Status Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                claim.id,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: context.textPrimary,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: claim.status.bgColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  claim.status.label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: claim.status.color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Order: ${claim.orderId} • Submitted on ${claim.submittedAt.day}/${claim.submittedAt.month}/${claim.submittedAt.year}',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11.5,
              color: context.textSecondary,
            ),
          ),
          Divider(height: 18, color: context.borderColor),

          // Product & Description
          Text(
            'Product:',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: context.textSecondary,
            ),
          ),
          Text(
            claim.productName,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Reported Damage:',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: context.textSecondary,
            ),
          ),
          Text(
            claim.damageDescription,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              color: context.textPrimary,
              height: 1.35,
            ),
          ),

          const SizedBox(height: 10),

          // Media attachments summary
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (claim.videoPath != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0x307C3AED) : const Color(0xFFF5F3FF),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: isDark ? const Color(0x607C3AED) : const Color(0xFFDDD6FE)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.videocam_rounded,
                          size: 14, color: Color(0xFF7C3AED)),
                      const SizedBox(width: 4),
                      Text(
                        'Unboxing Video Attached',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isDark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9),
                        ),
                      ),
                    ],
                  ),
                ),
              if (claim.photoPaths.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0x302563EB) : const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: isDark ? const Color(0x602563EB) : const Color(0xFFBFDBFE)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.photo_library_outlined,
                          size: 14, color: Color(0xFF2563EB)),
                      const SizedBox(width: 4),
                      Text(
                        '${claim.photoPaths.length} Photos Attached',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          if (claim.adminNotes != null &&
              claim.adminNotes!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDark ? context.surfaceSubtleBg : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: context.borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Support Team Note:',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    claim.adminNotes!,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),

          // Action shortcut: Inquire on WhatsApp
          SizedBox(
            width: double.infinity,
            height: 38,
            child: OutlinedButton.icon(
              onPressed: () {
                final cleanPhone = policy.supportWhatsapp
                    .replaceAll('+', '')
                    .replaceAll(' ', '')
                    .replaceAll('-', '');
                _launchUrl(
                  'https://wa.me/$cleanPhone?text=Hi Edukkit Support, I would like an update on my Damage Claim ${claim.id} for Order ${claim.orderId}.',
                );
              },
              icon: const Icon(Icons.chat_outlined, size: 16),
              label: Text(
                'Inquire on WhatsApp',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF059669),
                side: BorderSide(color: isDark ? const Color(0x60059669) : const Color(0xFFA7F3D0)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

