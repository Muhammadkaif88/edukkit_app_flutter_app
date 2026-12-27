import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../auth/login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final List<String> _languages = [
    'English',
    'Malayalam',
  ];

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final settings = Provider.of<SettingsProvider>(context);
    final isGuest = auth.role == UserRole.guest;
    final firebaseUser = FirebaseAuth.instance.currentUser;
    final isGoogleLinked = firebaseUser != null &&
        firebaseUser.providerData.any((p) => p.providerId == 'google.com');

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF6F7FB);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textPrimaryColor = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF2D2D2D);
    final textSecondaryColor = isDark ? const Color(0xFF94A3B8) : Colors.grey.shade500;
    final dividerColor = isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);

    // Font size slider value
    double sliderVal = 1.0;
    if (settings.fontSizeScale <= 0.88) {
      sliderVal = 0.85;
    } else if (settings.fontSizeScale >= 1.12) {
      sliderVal = 1.15;
    }

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: const Color(0xFF4A40DF),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          settings.tr('settings'),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        physics: const BouncingScrollPhysics(),
        children: [
          // ── App Settings ────────────────────────────────────────────
          _buildSectionHeader(Icons.tune_rounded, settings.tr('appSettings')),
          const SizedBox(height: 8),
          _buildCard(
            cardColor: cardColor,
            children: [
              // Dark Mode
              _buildSwitchTile(
                icon: Icons.dark_mode_outlined,
                iconBg: const Color(0xFF3D3D9F),
                title: settings.tr('darkMode'),
                subtitle: settings.isDarkMode
                    ? settings.tr('darkThemeEnabled')
                    : settings.tr('lightThemeEnabled'),
                value: settings.isDarkMode,
                textColor: textPrimaryColor,
                subtextColor: textSecondaryColor,
                onChanged: (v) => settings.toggleDarkMode(v),
              ),
              _buildDivider(dividerColor),
              // Language
              _buildNavigateTile(
                icon: Icons.language_outlined,
                iconBg: const Color(0xFF2E7D32),
                title: settings.tr('language'),
                subtitle: settings.language == 'Malayalam' ? 'മലയാളം' : 'English',
                textColor: textPrimaryColor,
                subtextColor: textSecondaryColor,
                onTap: () => _showLanguagePicker(context, settings),
              ),
              _buildDivider(dividerColor),
              // Notifications Master Switch
              _buildSwitchTile(
                icon: Icons.notifications_outlined,
                iconBg: const Color(0xFFE65100),
                title: settings.tr('notifications'),
                subtitle: settings.notificationsEnabled
                    ? settings.tr('allNotificationsOn')
                    : settings.tr('allNotificationsOff'),
                value: settings.notificationsEnabled,
                textColor: textPrimaryColor,
                subtextColor: textSecondaryColor,
                onChanged: (v) => settings.setNotificationsEnabled(v),
              ),
              if (settings.notificationsEnabled) ...[
                _buildDivider(dividerColor),
                _buildSwitchTile(
                  icon: Icons.mail_outline,
                  iconBg: const Color(0xFF0277BD),
                  title: settings.tr('emailNotifications'),
                  subtitle: settings.tr('emailNotificationsSubtitle'),
                  value: settings.emailNotificationsEnabled,
                  textColor: textPrimaryColor,
                  subtextColor: textSecondaryColor,
                  onChanged: (v) => settings.setEmailNotificationsEnabled(v),
                  indent: true,
                ),
                _buildDivider(dividerColor),
                _buildSwitchTile(
                  icon: Icons.phone_android_outlined,
                  iconBg: const Color(0xFF6A1B9A),
                  title: settings.tr('pushNotifications'),
                  subtitle: settings.tr('pushNotificationsSubtitle'),
                  value: settings.pushNotificationsEnabled,
                  textColor: textPrimaryColor,
                  subtextColor: textSecondaryColor,
                  onChanged: (v) =>
                      settings.setPushNotificationsEnabled(v, context),
                  indent: true,
                ),
              ],
              _buildDivider(dividerColor),
              // Font Size Slider
              _buildFontSizeTile(
                context,
                settings,
                sliderVal,
                textPrimaryColor,
                textSecondaryColor,
              ),
            ],
          ),

          const SizedBox(height: 24),

          // ── Privacy & Security ──────────────────────────────────────
          _buildSectionHeader(Icons.security_outlined, settings.tr('privacySecurity')),
          const SizedBox(height: 8),
          _buildCard(
            cardColor: cardColor,
            children: [
              // Change password (only for email users)
              if (!isGuest && firebaseUser != null)
                _buildNavigateTile(
                  icon: Icons.lock_outline,
                  iconBg: const Color(0xFFC62828),
                  title: settings.tr('changePassword'),
                  subtitle: settings.tr('changePasswordSubtitle'),
                  textColor: textPrimaryColor,
                  subtextColor: textSecondaryColor,
                  onTap: () => _showChangePasswordSheet(context, firebaseUser.email),
                ),
              if (!isGuest && firebaseUser != null) _buildDivider(dividerColor),
              // Google linked account
              _buildNavigateTile(
                icon: Icons.g_mobiledata,
                iconBg: const Color(0xFF1565C0),
                title: settings.tr('googleAccount'),
                subtitle: isGoogleLinked
                    ? (firebaseUser.email ?? settings.tr('linkedToAccount'))
                    : settings.tr('notLinked'),
                textColor: textPrimaryColor,
                subtextColor: textSecondaryColor,
                trailing: isGoogleLinked
                    ? _buildBadge(settings.tr('linked'), const Color(0xFF2E7D32))
                    : _buildBadge(settings.tr('link'), const Color(0xFF4A40DF)),
                onTap: isGoogleLinked
                    ? () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Google account is linked: ${firebaseUser.email}',
                            ),
                            backgroundColor: const Color(0xFF2E7D32),
                          ),
                        );
                      }
                    : () => settings.linkGoogleAccount(context),
              ),
              _buildDivider(dividerColor),
              // Login / Sign Up / Logout
              _buildNavigateTile(
                icon: isGuest ? Icons.login_rounded : Icons.logout_rounded,
                iconBg: isGuest ? const Color(0xFF4A40DF) : const Color(0xFFB71C1C),
                title: isGuest ? settings.tr('loginSignUp') : settings.tr('logout'),
                subtitle: isGuest
                    ? settings.tr('loginSubtitle')
                    : 'Signed in as ${auth.userName}',
                textColor: isGuest ? textPrimaryColor : Colors.redAccent,
                subtextColor: textSecondaryColor,
                titleColor: isGuest ? null : Colors.redAccent,
                onTap: isGuest
                    ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const LoginScreen(),
                          ),
                        );
                      }
                    : () => _showLogoutDialog(context, auth, settings),
                showArrow: isGuest,
              ),
            ],
          ),

          const SizedBox(height: 24),

          // ── App Info ────────────────────────────────────────────────
          _buildSectionHeader(Icons.info_outline_rounded, settings.tr('appInfo')),
          const SizedBox(height: 8),
          _buildCard(
            cardColor: cardColor,
            children: [
              _buildNavigateTile(
                icon: Icons.verified_outlined,
                iconBg: const Color(0xFF00695C),
                title: settings.tr('version'),
                subtitle: 'v1.0.0 (Build 1)',
                textColor: textPrimaryColor,
                subtextColor: textSecondaryColor,
                showArrow: false,
              ),
              _buildDivider(dividerColor),
              _buildNavigateTile(
                icon: Icons.info_outline,
                iconBg: const Color(0xFF4527A0),
                title: settings.tr('aboutEdukkit'),
                subtitle: settings.tr('aboutSubtitle'),
                textColor: textPrimaryColor,
                subtextColor: textSecondaryColor,
                onTap: () => _showAboutSheet(context, settings),
              ),
              _buildDivider(dividerColor),
              _buildNavigateTile(
                icon: Icons.article_outlined,
                iconBg: const Color(0xFF37474F),
                title: settings.tr('termsConditions'),
                subtitle: settings.tr('termsSubtitle'),
                textColor: textPrimaryColor,
                subtextColor: textSecondaryColor,
                onTap: () => _showTermsSheet(context),
              ),
              _buildDivider(dividerColor),
              _buildNavigateTile(
                icon: Icons.privacy_tip_outlined,
                iconBg: const Color(0xFF1B5E20),
                title: settings.tr('privacyPolicy'),
                subtitle: settings.tr('privacySubtitle'),
                textColor: textPrimaryColor,
                subtextColor: textSecondaryColor,
                onTap: () => _showPrivacySheet(context),
              ),
            ],
          ),

          const SizedBox(height: 32),

          // Footer
          Center(
            child: Text(
              settings.tr('copyright'),
              style: TextStyle(
                color: isDark ? const Color(0xFF64748B) : Colors.grey.shade500,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ── Section Header ─────────────────────────────────────────────────
  Widget _buildSectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF4A40DF), size: 18),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF4A40DF),
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  // ── Card Container ─────────────────────────────────────────────────
  Widget _buildCard({
    required List<Widget> children,
    required Color cardColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  // ── Switch Tile ────────────────────────────────────────────────────
  Widget _buildSwitchTile({
    required IconData icon,
    required Color iconBg,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required Color textColor,
    required Color subtextColor,
    bool indent = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(
        left: indent ? 32 : 16,
        right: 12,
        top: 12,
        bottom: 12,
      ),
      child: Row(
        children: [
          _buildIconBox(icon, iconBg, small: indent),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: indent ? 14 : 15,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: subtextColor,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: const Color(0xFF4A40DF),
          ),
        ],
      ),
    );
  }

  // ── Navigate Tile ──────────────────────────────────────────────────
  Widget _buildNavigateTile({
    required IconData icon,
    required Color iconBg,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
    Widget? trailing,
    Color? titleColor,
    required Color textColor,
    required Color subtextColor,
    bool showArrow = true,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            _buildIconBox(icon, iconBg),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: titleColor ?? textColor,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: subtextColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            trailing ??
                (showArrow
                    ? Icon(Icons.chevron_right,
                        color: Colors.grey.shade400, size: 22)
                    : const SizedBox.shrink()),
          ],
        ),
      ),
    );
  }

  // ── Font Size Tile ─────────────────────────────────────────────────
  Widget _buildFontSizeTile(
    BuildContext context,
    SettingsProvider settings,
    double sliderVal,
    Color textColor,
    Color subtextColor,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildIconBox(Icons.text_fields_rounded, const Color(0xFF4527A0)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      settings.tr('fontSize'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                    Text(
                      settings.fontSizeLabel,
                      style: TextStyle(
                        fontSize: 12,
                        color: subtextColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const SizedBox(width: 54),
              const Text('A', style: TextStyle(fontSize: 12, color: Colors.grey)),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: const Color(0xFF4A40DF),
                    thumbColor: const Color(0xFF4A40DF),
                    inactiveTrackColor: const Color(0xFFD0CEFF),
                    overlayColor: const Color(0x334A40DF),
                    trackHeight: 3,
                  ),
                  child: Slider(
                    value: sliderVal,
                    min: 0.85,
                    max: 1.15,
                    divisions: 2,
                    onChanged: (v) => settings.setFontSize(v),
                  ),
                ),
              ),
              const Text(
                'A',
                style: TextStyle(
                  fontSize: 19,
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Icon Box ───────────────────────────────────────────────────────
  Widget _buildIconBox(IconData icon, Color bg, {bool small = false}) {
    final size = small ? 34.0 : 40.0;
    final iconSize = small ? 18.0 : 22.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: Colors.white, size: iconSize),
    );
  }

  Widget _buildDivider(Color dividerColor) =>
      Divider(height: 1, indent: 70, endIndent: 16, color: dividerColor);

  Widget _buildBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ── Language Picker ────────────────────────────────────────────────
  void _showLanguagePicker(BuildContext context, SettingsProvider settings) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                settings.tr('chooseLanguage'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ..._languages.map(
                (lang) {
                  final isSelected = settings.language == lang;
                  final displayTitle = lang == 'Malayalam' ? 'മലയാളം' : 'English';
                  return ListTile(
                    leading: Icon(
                      isSelected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: const Color(0xFF4A40DF),
                    ),
                    title: Text(
                      displayTitle,
                      style: TextStyle(
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    onTap: () {
                      settings.setLanguage(lang);
                      Navigator.pop(ctx);
                    },
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  // ── Change Password Sheet ──────────────────────────────────────────
  void _showChangePasswordSheet(BuildContext context, String? email) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Reset Password',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              email != null
                  ? 'We will send a secure password reset link to your registered email:\n$email'
                  : 'Enter your email address to receive password reset instructions.',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  if (email != null && email.isNotEmpty) {
                    try {
                      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Password reset link sent to $email'),
                            backgroundColor: const Color(0xFF2E7D32),
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Failed to send reset link: $e'),
                            backgroundColor: const Color(0xFFC62828),
                          ),
                        );
                      }
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4A40DF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Send Reset Link',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Logout Confirm Dialog ──────────────────────────────────────────
  void _showLogoutDialog(
    BuildContext context,
    AuthProvider auth,
    SettingsProvider settings,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          settings.tr('logoutConfirmTitle'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(settings.tr('logoutConfirmMsg')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              settings.tr('cancel'),
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx); // close dialog
              await auth.logout();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: Text(
              settings.tr('logout'),
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // ── About Sheet ────────────────────────────────────────────────────
  void _showAboutSheet(BuildContext context, SettingsProvider settings) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFF4A40DF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.school, color: Colors.white, size: 40),
              ),
              const SizedBox(height: 16),
              const Text(
                'Edukkit',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                settings.tr('tagline'),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF4A40DF),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                settings.tr('aboutDesc'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildInfoChip(Icons.location_on_outlined, 'Kerala, India'),
                  const SizedBox(width: 12),
                  _buildInfoChip(Icons.verified_outlined, 'v1.0.0 (Build 1)'),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  // ── Terms & Conditions Sheet ──────────────────────────────────────
  void _showTermsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.92,
        minChildSize: 0.5,
        expand: false,
        builder: (ctx, scrollCtrl) => Padding(
          padding: const EdgeInsets.all(24),
          child: ListView(
            controller: scrollCtrl,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Terms & Conditions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              const Text(
                '1. Hardware & Store Orders:\nAll electronics, sensors, development boards, and DIY kits sold on Edukkit Store are quality checked. Orders are delivered within standard shipping timelines across Kerala (₹70) and outside Kerala (₹100).\n\n2. Online Payments:\nPayments are securely processed via Cashfree Payment Gateway with 256-bit encryption. UPI, Debit/Credit Cards, and Net Banking are supported.\n\n3. Course Access & Learning:\nEnrolled courses and lesson content are for educational use. Offline DRM protection ensures secure video playback on registered devices.\n\n4. Contact & Support:\nFor support inquiries, contact support@edukkit.com or use the Help & Support screen.',
                style: TextStyle(fontSize: 13, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Privacy Policy Sheet ──────────────────────────────────────────
  void _showPrivacySheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.92,
        minChildSize: 0.5,
        expand: false,
        builder: (ctx, scrollCtrl) => Padding(
          padding: const EdgeInsets.all(24),
          child: ListView(
            controller: scrollCtrl,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Privacy Policy',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              const Text(
                '1. Data Collection:\nWe collect basic account information (name, email, shipping address) to process hardware orders and save course learning progress.\n\n2. Payment Security:\nWe do NOT store card numbers, CVVs, UPI PINs, or bank passwords. All payments are encrypted and handled directly by Cashfree Payment Gateway.\n\n3. Device Preferences:\nTheme, language, and font size preferences are stored locally on your device using encrypted storage.\n\n4. Data Protection:\nYour personal information is never sold to third parties and is handled with industry-standard security protocols.',
                style: TextStyle(fontSize: 13, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEEEBFF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: const Color(0xFF4A40DF), size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF4A40DF),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
