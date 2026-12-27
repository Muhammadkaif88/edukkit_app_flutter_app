import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/core.dart';
import 'controllers/store_controller.dart';
import 'store_report_damage_screen.dart';

/// Dedicated Edukkit Store Terms & Return Policy Screen
/// Structured specifically for electronics hardware, DIY kits, sensors, and robotics.
class StoreReturnPolicyScreen extends StatefulWidget {
  const StoreReturnPolicyScreen({super.key});

  @override
  State<StoreReturnPolicyScreen> createState() =>
      _StoreReturnPolicyScreenState();
}

class _StoreReturnPolicyScreenState extends State<StoreReturnPolicyScreen> {
  // Expansion state map for accordion sections (all open by default or selectively opened)
  final Set<int> _expandedSections = {0, 4, 5}; // Open key sections by default

  void _toggleSection(int index) {
    setState(() {
      if (_expandedSections.contains(index)) {
        _expandedSections.remove(index);
      } else {
        _expandedSections.add(index);
      }
    });
  }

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
              'Terms & Return Policy',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
                letterSpacing: -0.2,
              ),
            ),
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Hero Header ──
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF5B50EC), Color(0xFF3730A3)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x185B50EC),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'STORE POLICY',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const Spacer(),
                          const Icon(
                            Icons.verified_user_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Return & Refund Policy',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Please review our product and delivery policy.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // ── Core Dispatch Guarantee Notice ──
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0x302563EB) : const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: isDark ? const Color(0x602563EB) : const Color(0xFFBFDBFE), width: 1.2),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Color(0xFF2563EB),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          policy.policyHeadline,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1E40AF),
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // ── 9 Structured Policy Sections ──

                // ── Section 1: Product Inspection ──
                _buildAccordionSection(
                  context,
                  index: 0,
                  icon: Icons.fact_check_outlined,
                  iconColor: const Color(0xFF2563EB),
                  iconBg: isDark ? const Color(0x302563EB) : const Color(0xFFEFF6FF),
                  title: '1. Product Inspection & Dispatch',
                  subtitle: 'Quality checked before leaving warehouse',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildBulletPoint(
                        context,
                        'All Edukkit Store products are checked, tested and securely packed with anti-static (ESD) packaging before dispatch.',
                      ),
                      const SizedBox(height: 6),
                      _buildBulletPoint(
                        context,
                        'We ensure that electronic dev boards, sensors, motors, modules and DIY kit contents match strict operational standards before shipment.',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // ── Section 2: No General Returns ──
                _buildAccordionSection(
                  context,
                  index: 1,
                  icon: Icons.remove_shopping_cart_outlined,
                  iconColor: const Color(0xFF475569),
                  iconBg: isDark ? const Color(0x3064748B) : const Color(0xFFF1F5F9),
                  title: '2. No General Returns',
                  subtitle: 'No returns for change of mind',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildBulletPoint(
                        context,
                        'Because we sell electronics, components and technology products, we do not accept general returns, exchanges or refund requests simply because a product is no longer wanted, ordered by mistake, or the customer has changed their mind.',
                      ),
                      const SizedBox(height: 8),
                      _buildBulletPoint(
                        context,
                        'Products cannot be returned for reasons such as change of mind, incorrect selection, compatibility issues caused by the customer, or simply because the product is no longer required.',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // ── Section 3: No General Refunds ──
                _buildAccordionSection(
                  context,
                  index: 2,
                  icon: Icons.money_off_csred_outlined,
                  iconColor: const Color(0xFF475569),
                  iconBg: isDark ? const Color(0x3064748B) : const Color(0xFFF1F5F9),
                  title: '3. No General Refunds',
                  subtitle: 'Refund rules for correctly delivered items',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildBulletPoint(
                        context,
                        'Refunds are not available for products that are delivered correctly and are not damaged.',
                      ),
                      const SizedBox(height: 6),
                      _buildBulletPoint(
                        context,
                        'Please review the product specifications, voltage limits, and compatibility requirements carefully before placing an order.',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // ── Section 4: No General Replacement ──
                _buildAccordionSection(
                  context,
                  index: 3,
                  icon: Icons.swap_horizontal_circle_outlined,
                  iconColor: const Color(0xFF475569),
                  iconBg: isDark ? const Color(0x3064748B) : const Color(0xFFF1F5F9),
                  title: '4. No General Replacement',
                  subtitle: 'Replacement criteria',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildBulletPoint(
                        context,
                        'Replacement is not available for products that are delivered in proper condition.',
                      ),
                      const SizedBox(height: 6),
                      _buildBulletPoint(
                        context,
                        'For DIY kits and maker hardware, our support team offers technical assistance and code/circuit schematics to help you build successfully.',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // ── Section 5: Damaged Product Claims (THE ONLY MAJOR EXCEPTION) ──
                _buildAccordionSection(
                  context,
                  index: 4,
                  icon: Icons.warning_amber_rounded,
                  iconColor: const Color(0xFFEA580C),
                  iconBg: isDark ? const Color(0x30EA580C) : const Color(0xFFFFF7ED),
                  borderColor: isDark ? const Color(0x80EA580C) : const Color(0xFFFDBA74),
                  title: '5. Received a Damaged Item?',
                  subtitle: 'The sole eligible exception',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0x30EA580C) : const Color(0xFFFFF7ED),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isDark ? const Color(0x60EA580C) : const Color(0xFFFED7AA)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              color: Color(0xFFEA580C),
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                policy.reportingDeadlineText,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? const Color(0xFFFDBA74) : const Color(0xFFC2410C),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildBulletPoint(
                        context,
                        'If your order arrives physically damaged or appears to have been damaged during delivery, contact Edukkit Support as soon as possible.',
                      ),
                      const SizedBox(height: 6),
                      _buildBulletPoint(
                        context,
                        'Damaged-item claims are reviewed individually.',
                      ),
                      const SizedBox(height: 6),
                      _buildBulletPoint(
                        context,
                        'Eligible damaged-item claims will be reviewed by Edukkit Support and resolved according to the applicable policy.',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // ── Section 6: Unboxing Video Requirement (HIGHLIGHTED CARD) ──
                _buildUnboxingVideoCard(context),

                const SizedBox(height: 12),

                // ── Section 7: Damage Claim Process ──
                _buildAccordionSection(
                  context,
                  index: 6,
                  icon: Icons.timeline_rounded,
                  iconColor: const Color(0xFF5B50EC),
                  iconBg: isDark ? const Color(0x305B50EC) : const Color(0xFFEEF2FF),
                  title: '7. Damage Claim Process',
                  subtitle: 'How claims are submitted & processed',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProcessStep(
                        context,
                        step: 'Step 1',
                        title: 'Fill Damage Report Form',
                        desc:
                            'Provide your Order ID, select the damaged product, and describe the issue.',
                      ),
                      _buildProcessStep(
                        context,
                        step: 'Step 2',
                        title: 'Attach Unboxing Video & Photos',
                        desc:
                            'Upload continuous unboxing footage (MP4/MOV) and clear photos of damage & shipping label.',
                      ),
                      _buildProcessStep(
                        context,
                        step: 'Step 3',
                        title: 'Support Review',
                        desc:
                            'Our team will verify the footage, seal integrity, and transit records.',
                      ),
                      _buildProcessStep(
                        context,
                        step: 'Step 4',
                        title: 'Resolution',
                        desc:
                            'You will receive claim updates directly in the app and via email/WhatsApp.',
                        isLast: true,
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 42,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const StoreReportDamageScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.report_problem_outlined,
                              size: 16),
                          label: Text(
                            'Report Damaged Item →',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEA580C),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // ── Section 8: Claim Review & Statuses ──
                _buildAccordionSection(
                  context,
                  index: 7,
                  icon: Icons.rule_folder_outlined,
                  iconColor: const Color(0xFF0D9488),
                  iconBg: isDark ? const Color(0x300D9488) : const Color(0xFFF0FDFA),
                  title: '8. Claim Review Statuses',
                  subtitle: 'Understanding claim lifecycle stages',
                  child: Column(
                    children: [
                      _buildStatusRow(
                        context,
                        status: 'Under Review',
                        color: const Color(0xFFD97706),
                        bgColor: isDark ? const Color(0x30D97706) : const Color(0xFFFEF3C7),
                        desc:
                            'Our support team is reviewing your order details, photos, and unboxing video.',
                      ),
                      const SizedBox(height: 8),
                      _buildStatusRow(
                        context,
                        status: 'Approved',
                        color: const Color(0xFF059669),
                        bgColor: isDark ? const Color(0x30059669) : const Color(0xFFD1FAE5),
                        desc:
                            'Claim verified. Resolution initiated per store guidelines.',
                      ),
                      const SizedBox(height: 8),
                      _buildStatusRow(
                        context,
                        status: 'Additional Info Required',
                        color: const Color(0xFF0284C7),
                        bgColor: isDark ? const Color(0x300284C7) : const Color(0xFFE0F2FE),
                        desc:
                            'Further photos, video angle, or order clarification requested.',
                      ),
                      const SizedBox(height: 8),
                      _buildStatusRow(
                        context,
                        status: 'Rejected',
                        color: const Color(0xFFDC2626),
                        bgColor: isDark ? const Color(0x30DC2626) : const Color(0xFFFEE2E2),
                        desc:
                            'Claim does not meet damaged-in-transit criteria or unboxing video was missing/incomplete.',
                      ),
                      const SizedBox(height: 8),
                      _buildStatusRow(
                        context,
                        status: 'Resolved',
                        color: const Color(0xFF7C3AED),
                        bgColor: isDark ? const Color(0x307C3AED) : const Color(0xFFEDE9FE),
                        desc:
                            'Claim concluded and closed with customer communication.',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // ── Section 9: Contact Support ──
                _buildAccordionSection(
                  context,
                  index: 8,
                  icon: Icons.headset_mic_outlined,
                  iconColor: const Color(0xFF5B50EC),
                  iconBg: isDark ? const Color(0x305B50EC) : const Color(0xFFEEF2FF),
                  title: '9. Contact Support',
                  subtitle: 'Official help channels & hours',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'For any questions regarding your order, delivery or policy terms, contact Edukkit Support:',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          color: context.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => _launchUrl(
                                  'mailto:${policy.supportEmail}?subject=Store Policy Inquiry'),
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: isDark ? context.surfaceSubtleBg : const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: context.borderColor),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.email_outlined,
                                        size: 16, color: Color(0xFF2563EB)),
                                    const SizedBox(height: 4),
                                    Text(
                                      policy.supportEmail,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: context.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                final cleanPhone = policy.supportWhatsapp
                                    .replaceAll('+', '')
                                    .replaceAll(' ', '')
                                    .replaceAll('-', '');
                                _launchUrl(
                                    'https://wa.me/$cleanPhone?text=Hi Edukkit Support, I have a policy inquiry.');
                              },
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: isDark ? context.surfaceSubtleBg : const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: context.borderColor),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.chat_outlined,
                                        size: 16, color: Color(0xFF059669)),
                                    const SizedBox(height: 4),
                                    Text(
                                      policy.supportWhatsapp,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: context.textPrimary,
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
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Unboxing Video Highlight Card ──
  Widget _buildUnboxingVideoCard(BuildContext context) {
    final isDark = context.isDarkMode;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0x287C3AED) : const Color(0xFFF5F3FF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? const Color(0x607C3AED) : const Color(0xFFDDD6FE),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x20000000) : const Color(0x067C3AED),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF7C3AED),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.videocam_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '📹 Unboxing Video Required',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: isDark ? const Color(0xFFDDD6FE) : const Color(0xFF5B21B6),
                      ),
                    ),
                    Text(
                      'Mandatory for all damaged-item claims',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        color: isDark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Please record a continuous video while opening your package.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isDark ? const Color(0xFFEDE9FE) : const Color(0xFF4C1D95),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'The video should clearly show:',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? const Color(0xFFDDD6FE) : const Color(0xFF5B21B6),
            ),
          ),
          const SizedBox(height: 8),
          _buildNumberedRequirement(context, '1', 'The sealed package before opening'),
          _buildNumberedRequirement(
              context, '2', 'Shipping label / order information clearly legible'),
          _buildNumberedRequirement(context, '3', 'All sides of the outer package'),
          _buildNumberedRequirement(context, '4', 'Opening the sealed package on camera'),
          _buildNumberedRequirement(context, '5', 'The product and internal packaging'),
          _buildNumberedRequirement(context, '6', 'Any visible damage on components'),
          _buildNumberedRequirement(
              context, '7', 'Accessories and included items inside box'),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark ? context.cardBg : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isDark ? const Color(0x607C3AED) : const Color(0xFFDDD6FE)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline,
                    color: Color(0xFF7C3AED), size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Without an unboxing video showing the package being opened, a damaged-item claim may not be eligible for replacement or other resolution.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: isDark ? const Color(0xFFDDD6FE) : const Color(0xFF5B21B6),
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNumberedRequirement(BuildContext context, String num, String text) {
    final isDark = context.isDarkMode;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: const Color(0xFF7C3AED).withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                num,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: isDark ? const Color(0xFFA78BFA) : const Color(0xFF6D28D9),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: isDark ? const Color(0xFFEDE9FE) : const Color(0xFF4C1D95),
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccordionSection(
    BuildContext context, {
    required int index,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required Widget child,
    Color? borderColor,
  }) {
    final isDark = context.isDarkMode;
    final isExpanded = _expandedSections.contains(index);

    return Container(
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: borderColor ?? context.borderColor,
          width: borderColor != null ? 1.4 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x28000000) : const Color(0x03000000),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => _toggleSection(index),
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: iconColor, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: context.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          subtitle,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            color: context.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: context.textSecondary,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            Divider(height: 1, color: context.borderColor),
            Padding(
              padding: const EdgeInsets.all(14),
              child: child,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBulletPoint(BuildContext context, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 6),
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            color: context.textSecondary,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              color: context.textPrimary,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProcessStep(
    BuildContext context, {
    required String step,
    required String title,
    required String desc,
    bool isLast = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF5B50EC),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                step,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            if (!isLast)
              Container(
                width: 1.5,
                height: 30,
                color: context.borderColor,
                margin: const EdgeInsets.symmetric(vertical: 4),
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    color: context.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusRow(
    BuildContext context, {
    required String status,
    required Color color,
    required Color bgColor,
    required String desc,
  }) {
    final isDark = context.isDarkMode;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? context.surfaceSubtleBg : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              status,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            desc,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11.5,
              color: context.textSecondary,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

