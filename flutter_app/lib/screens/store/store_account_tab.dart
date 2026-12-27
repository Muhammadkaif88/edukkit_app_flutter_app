import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/core.dart';
import 'store_wishlist_screen.dart';
import 'store_saved_addresses_screen.dart';
import 'store_help_support_screen.dart';
import 'store_return_policy_screen.dart';
import '../profile/profile_screen.dart';

/// Store Account Tab Screen
class StoreAccountTab extends StatelessWidget {
  final VoidCallback? onBackToHome;
  final ValueChanged<int>? onSwitchTab;

  const StoreAccountTab({
    super.key,
    this.onBackToHome,
    this.onSwitchTab,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top Header ──
              Row(
                children: [
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onBackToHome ?? () => Navigator.maybePop(context),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: context.circularButtonBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: context.borderColor),
                        ),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: context.buttonIconColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    'My Account',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: context.textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // ── User Profile Card ──
              InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ProfileScreen(),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.cardBg,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: context.borderColor,
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isDark ? const Color(0x28000000) : const Color(0x06000000),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF5B50EC), Color(0xFF7C3AED)],
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.person_rounded,
                            size: 32,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Muhammed Kaif',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: context.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'kaif@edukkit.com • +91 98765 43210',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                color: context.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: context.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // ── Store Options Group 1: Shopping & User Management ──
              _buildOptionsGroup(
                context: context,
                children: [
                  _buildOptionTile(
                    context: context,
                    icon: Icons.person_outline_rounded,
                    title: 'My Profile',
                    subtitle: 'Personal details and learning profile',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ProfileScreen(),
                        ),
                      );
                    },
                  ),
                  _buildOptionTile(
                    context: context,
                    icon: Icons.inventory_2_outlined,
                    title: 'My Orders',
                    subtitle: 'Track past & active store deliveries',
                    onTap: () => onSwitchTab?.call(3), // switch to Orders tab
                  ),
                  _buildOptionTile(
                    context: context,
                    icon: Icons.location_on_outlined,
                    title: 'Saved Addresses',
                    subtitle: 'Manage your delivery addresses',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const StoreSavedAddressesScreen(),
                        ),
                      );
                    },
                  ),
                  _buildOptionTile(
                    context: context,
                    icon: Icons.favorite_border_rounded,
                    title: 'Wishlist',
                    subtitle: 'Saved robotics & electronics components',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const StoreWishlistScreen(),
                        ),
                      );
                    },
                  ),
                  _buildOptionTile(
                    context: context,
                    icon: Icons.notifications_none_rounded,
                    title: 'Notifications',
                    subtitle: 'Order updates and promotional offers',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'No new notifications right now.',
                            style: GoogleFonts.plusJakartaSans(),
                          ),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: const Color(0xFF5B50EC),
                        ),
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // ── Store Options Group 2: Support & Policies ──
              _buildOptionsGroup(
                context: context,
                children: [
                  _buildOptionTile(
                    context: context,
                    icon: Icons.headset_mic_outlined,
                    title: 'Help & Support',
                    subtitle: 'Get help with your order or product',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StoreHelpSupportScreen(
                            onSwitchTab: onSwitchTab,
                          ),
                        ),
                      );
                    },
                  ),
                  _buildOptionTile(
                    context: context,
                    icon: Icons.policy_outlined,
                    title: 'Terms & Return Policy',
                    subtitle: 'Review our return & damaged-item policy',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const StoreReturnPolicyScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // ── Exit Store Option ──
              Container(
                decoration: BoxDecoration(
                  color: context.cardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: context.borderColor, width: 1.2),
                ),
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark ? context.surfaceSubtleBg : const Color(0xFFEEF2FF),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.logout_rounded,
                      color: Color(0xFF5B50EC),
                      size: 20,
                    ),
                  ),
                  title: Text(
                    'Exit Store',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF5B50EC),
                    ),
                  ),
                  subtitle: Text(
                    'Return to Edukkit learning app',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      color: context.textSecondary,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: Color(0xFF5B50EC),
                  ),
                  onTap: onBackToHome ?? () => Navigator.maybePop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionsGroup({
    required BuildContext context,
    required List<Widget> children,
  }) {
    final isDark = context.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x28000000) : const Color(0x04000000),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildOptionTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final isDark = context.isDarkMode;

    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isDark ? context.surfaceSubtleBg : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: isDark ? context.textPrimary : const Color(0xFF0F172A), size: 20),
      ),
      title: Text(
        title,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: context.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11.5,
          color: context.textSecondary,
        ),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios_rounded,
        size: 14,
        color: context.textSecondary,
      ),
      onTap: onTap,
    );
  }
}

