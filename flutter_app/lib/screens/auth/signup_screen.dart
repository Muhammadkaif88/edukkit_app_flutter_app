import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../main_navigation_screen.dart';
import 'login_screen.dart';

/// Approved Edukkit Mobile Sign Up Screen
/// Exactly matches the visual reference design:
/// - Light background with subtle circuit traces and gear accents
/// - Top bar with Back button (left) and Language selector pill (right)
/// - Centered Edukkit 3D logo, brand title & tagline ("Learn • Build • Innovate")
/// - "Create Your Account! 🚀" and "Join Edukkit and start your learning journey"
/// - Large rounded white form card with soft drop shadow
/// - 5 cleanly styled input rows with soft purple icon badges (Full Name, Email, Phone Number, Password, Confirm Password)
/// - Custom purple checkbox for Terms & Conditions and Privacy Policy
/// - Full-width purple/indigo gradient Sign Up button with right arrow
/// - "OR" divider and white "Continue with Google" button
/// - Bottom "Already have an account? Login" navigation
/// - 3D gear accents (top-right) and 3D robotic rover (bottom-right)
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreedToTerms = true;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignUp() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      setState(() => _errorMessage = 'Please fill in all required fields.');
      return;
    }

    if (password != confirmPassword) {
      setState(() => _errorMessage = 'Passwords do not match.');
      return;
    }

    if (password.length < 6) {
      setState(() => _errorMessage = 'Password must be at least 6 characters long.');
      return;
    }

    if (!_agreedToTerms) {
      setState(() => _errorMessage = 'Please accept the Terms & Conditions.');
      return;
    }

    setState(() => _errorMessage = null);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    try {
      await authProvider.signUpWithEmailPassword(
        email,
        password,
        name,
        phone: _phoneController.text.trim(),
      );
      if (mounted && authProvider.isAuthenticated) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        final msg = e.toString().replaceFirst('Exception: ', '').trim();
        setState(() => _errorMessage = msg.isNotEmpty ? msg : 'Sign-up failed. Please try again.');
      }
    }
  }

  Future<void> _handleGoogleSignUp() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    try {
      await authProvider.signInWithGoogle();
      if (authProvider.role != UserRole.guest && mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      setState(() => _errorMessage = 'Google sign-up was not completed.');
    }
  }

  void _showTermsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Terms & Privacy Policy',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            color: const Color(0xFF0F172A),
          ),
        ),
        content: SingleChildScrollView(
          child: Text(
            'By using Edukkit, you agree to our terms of service, fair usage policies for courses and hardware kits, and privacy protocols ensuring your personal data is protected and never shared with third parties.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              height: 1.5,
              color: const Color(0xFF64748B),
            ),
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5B50EC),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              'Understood',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      body: SafeArea(
        child: Stack(
          children: [
            // Background Circuit, Gear & Tech Decorative Painter
            Positioned.fill(
              child: CustomPaint(
                painter: SignupTechBackgroundPainter(),
              ),
            ),

            // Single Non-Scrolling Responsive Page
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // ── Top Navigation Bar: Back Button + Language ────
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Back Arrow Button
                                GestureDetector(
                                  onTap: () => Navigator.pop(context),
                                  child: Container(
                                    padding: const EdgeInsets.all(7),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x060F172A),
                                          blurRadius: 4,
                                          offset: Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.arrow_back_rounded,
                                      size: 19,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                ),

                                // Language Selector Pill
                                _buildLanguageSelector(settingsProvider),
                              ],
                            ),

                            // ── Center Group: Brand + Heading + Form Card ────
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(height: 2),

                                // ── Edukkit Brand Identity ───────────────────
                                _buildBrandHeader(settingsProvider),

                                const SizedBox(height: 10),

                                // ── Create Your Account Heading ──────────────
                                Text(
                                  settingsProvider.tr('createAccount'),
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF0F172A),
                                    letterSpacing: -0.4,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  settingsProvider.tr('joinEdukkit'),
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w400,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),

                                const SizedBox(height: 12),

                                // ── Main Form Card ───────────────────────────
                                _buildFormCard(authProvider, settingsProvider),
                              ],
                            ),

                            // ── Bottom Navigation: Already have an account? Login ───
                            Padding(
                              padding: const EdgeInsets.only(top: 8, bottom: 6),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    settingsProvider.tr('alreadyAccount'),
                                    style: GoogleFonts.plusJakartaSans(
                                      color: const Color(0xFF64748B),
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => Navigator.pop(context),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                                      child: Text(
                                        settingsProvider.tr('loginBtn'),
                                        style: GoogleFonts.plusJakartaSans(
                                          color: const Color(0xFF5B50EC),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Language Selector Pill ──────────────────────────────────────────
  Widget _buildLanguageSelector(SettingsProvider settingsProvider) {
    return PopupMenuButton<String>(
      onSelected: (String lang) {
        settingsProvider.setLanguage(lang);
      },
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      offset: const Offset(0, 36),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'English',
          child: Text('English', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 13)),
        ),
        PopupMenuItem(
          value: 'Malayalam',
          child: Text('മലയാളം', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 13)),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
          boxShadow: const [
            BoxShadow(
              color: Color(0x060F172A),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.language_rounded, size: 16, color: Color(0xFF5B50EC)),
            const SizedBox(width: 6),
            Text(
              settingsProvider.language.isNotEmpty ? settingsProvider.language : 'English',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Color(0xFF64748B)),
          ],
        ),
      ),
    );
  }

  // ── Edukkit Brand Header ────────────────────────────────────────────
  Widget _buildBrandHeader(SettingsProvider settingsProvider) {
    return Column(
      children: [
        // Edukkit 3D Helmet/Box Logo Icon
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            boxShadow: const [
              BoxShadow(
                color: Color(0x205B50EC),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Image.asset(
              'assets/images/logo/edukkit_logo.png',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => Image.asset(
                'assets/logo/edukkit_logo.png',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF00C6FF), Color(0xFF0072FF), Color(0xFF7C3AED)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: const Center(
                    child: Text(
                      'e',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFFB800),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),

        // Brand Name
        Text(
          settingsProvider.tr('brandName'),
          style: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF0F172A),
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 2),

        // Tagline
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              settingsProvider.tr('learn'),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF64748B),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 5),
              child: Icon(Icons.circle, size: 3.5, color: Color(0xFF5B50EC)),
            ),
            Text(
              settingsProvider.tr('build'),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF64748B),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 5),
              child: Icon(Icons.circle, size: 3.5, color: Color(0xFF5B50EC)),
            ),
            Text(
              settingsProvider.tr('innovate'),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Main Form Card ──────────────────────────────────────────────────
  Widget _buildFormCard(AuthProvider authProvider, SettingsProvider settingsProvider) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0F172A),
            blurRadius: 20,
            offset: Offset(0, 6),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Full Name
          Row(
            children: [
              _buildFieldIconBadge(Icons.person_outline_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    hintText: settingsProvider.tr('fullName'),
                    hintStyle: GoogleFonts.plusJakartaSans(
                      color: const Color(0xFF94A3B8),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
            ],
          ),

          const Divider(color: Color(0xFFF1F5F9), height: 12, thickness: 1),

          // 2. Email
          Row(
            children: [
              _buildFieldIconBadge(Icons.mail_outline_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    hintText: settingsProvider.tr('email'),
                    hintStyle: GoogleFonts.plusJakartaSans(
                      color: const Color(0xFF94A3B8),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
            ],
          ),

          const Divider(color: Color(0xFFF1F5F9), height: 12, thickness: 1),

          // 3. Phone Number
          Row(
            children: [
              _buildFieldIconBadge(Icons.phone_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    hintText: settingsProvider.tr('phoneNumber'),
                    hintStyle: GoogleFonts.plusJakartaSans(
                      color: const Color(0xFF94A3B8),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
            ],
          ),

          const Divider(color: Color(0xFFF1F5F9), height: 12, thickness: 1),

          // 4. Password
          Row(
            children: [
              _buildFieldIconBadge(Icons.lock_outline_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    hintText: settingsProvider.tr('password'),
                    hintStyle: GoogleFonts.plusJakartaSans(
                      color: const Color(0xFF94A3B8),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _obscurePassword = !_obscurePassword),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    color: const Color(0xFF94A3B8),
                    size: 19,
                  ),
                ),
              ),
            ],
          ),

          const Divider(color: Color(0xFFF1F5F9), height: 12, thickness: 1),

          // 5. Confirm Password
          Row(
            children: [
              _buildFieldIconBadge(Icons.lock_outline_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirmPassword,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    hintText: settingsProvider.tr('confirmPassword'),
                    hintStyle: GoogleFonts.plusJakartaSans(
                      color: const Color(0xFF94A3B8),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    _obscureConfirmPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    color: const Color(0xFF94A3B8),
                    size: 19,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Error Banner if present
          if (_errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 15),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: GoogleFonts.plusJakartaSans(
                        color: const Color(0xFFDC2626),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Terms & Conditions Checkbox Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () => setState(() => _agreedToTerms = !_agreedToTerms),
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: _agreedToTerms ? const Color(0xFF5B50EC) : Colors.white,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: _agreedToTerms ? const Color(0xFF5B50EC) : const Color(0xFFCBD5E1),
                      width: 1.4,
                    ),
                  ),
                  child: _agreedToTerms
                      ? const Center(
                          child: Icon(
                            Icons.check_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      color: const Color(0xFF334155),
                      height: 1.3,
                    ),
                    children: [
                      TextSpan(text: settingsProvider.tr('iAgreeTo')),
                      TextSpan(
                        text: settingsProvider.tr('termsConditions'),
                        style: const TextStyle(
                          color: Color(0xFF5B50EC),
                          fontWeight: FontWeight.w700,
                        ),
                        recognizer: TapGestureRecognizer()..onTap = _showTermsDialog,
                      ),
                      TextSpan(text: settingsProvider.tr('andText')),
                      TextSpan(
                        text: settingsProvider.tr('privacyPolicy'),
                        style: const TextStyle(
                          color: Color(0xFF5B50EC),
                          fontWeight: FontWeight.w700,
                        ),
                        recognizer: TapGestureRecognizer()..onTap = _showTermsDialog,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // 4. Purple Gradient Sign Up Button
          Container(
            height: 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF5B50EC), Color(0xFF4F46E5)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(13),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x305B50EC),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: authProvider.isLoading ? null : _handleSignUp,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (authProvider.isLoading)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      else
                        Center(
                          child: Text(
                            settingsProvider.tr('signUpBtn'),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      if (!authProvider.isLoading)
                        const Align(
                          alignment: Alignment.centerRight,
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 17,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // 5. OR Divider
          Row(
            children: [
              const Expanded(child: Divider(color: Color(0xFFE2E8F0), thickness: 0.8)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  settingsProvider.tr('or'),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
              ),
              const Expanded(child: Divider(color: Color(0xFFE2E8F0), thickness: 0.8)),
            ],
          ),

          const SizedBox(height: 12),

          // 6. Continue with Google Button
          Container(
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x060F172A),
                  blurRadius: 5,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: authProvider.isLoading ? null : _handleGoogleSignUp,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const GoogleLogoWidget(size: 19),
                    const SizedBox(width: 9),
                    Text(
                      settingsProvider.tr('continueGoogle'),
                      style: GoogleFonts.plusJakartaSans(
                        color: const Color(0xFF1E293B),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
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

  // ── Input Field Soft Square Icon Badge ──────────────────────────────
  Widget _buildFieldIconBadge(IconData icon) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: const Color(0xFFF5F3FF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(
        child: Icon(
          icon,
          color: const Color(0xFF5B50EC),
          size: 17,
        ),
      ),
    );
  }
}

/// Subtle Tech, Circuit & Gear Background Painter for Sign Up Screen
class SignupTechBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = const Color(0xFF5B50EC).withValues(alpha: 0.045)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final dotPaint = Paint()
      ..color = const Color(0xFF5B50EC).withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    // Top-Right Gear Motif & Circuit Lines
    final gearCenter = Offset(size.width - 25, 75);
    final gearRadius = 22.0;

    // Outer Gear circle & teeth
    canvas.drawCircle(gearCenter, gearRadius, linePaint);
    canvas.drawCircle(gearCenter, gearRadius * 0.45, linePaint);

    for (int i = 0; i < 8; i++) {
      final angle = (i * 3.14159 / 4);
      final p1 = Offset(
        gearCenter.dx + (gearRadius - 2) * (angle == 0 ? 1 : (angle == 3.14159 ? -1 : 0)),
        gearCenter.dy + (gearRadius - 2) * (angle == 1.57079 ? 1 : (angle == 4.71238 ? -1 : 0)),
      );
      final p2 = Offset(
        gearCenter.dx + (gearRadius + 4) * (angle == 0 ? 1 : (angle == 3.14159 ? -1 : 0)),
        gearCenter.dy + (gearRadius + 4) * (angle == 1.57079 ? 1 : (angle == 4.71238 ? -1 : 0)),
      );
      canvas.drawLine(p1, p2, linePaint);
    }

    // Top-Right Circuit Trace extending from gear
    final path1 = Path();
    path1.moveTo(gearCenter.dx - 30, gearCenter.dy);
    path1.lineTo(size.width - 90, gearCenter.dy);
    path1.lineTo(size.width - 120, gearCenter.dy + 30);
    path1.lineTo(size.width - 150, gearCenter.dy + 30);
    canvas.drawPath(path1, linePaint);
    canvas.drawCircle(Offset(size.width - 150, gearCenter.dy + 30), 2.5, dotPaint);

    // Left-Edge Hex & Circuit Trace
    final path2 = Path();
    path2.moveTo(0, size.height * 0.65);
    path2.lineTo(30, size.height * 0.65);
    path2.lineTo(55, size.height * 0.65 + 25);
    path2.lineTo(55, size.height * 0.65 + 70);
    canvas.drawPath(path2, linePaint);
    canvas.drawCircle(Offset(55, size.height * 0.65 + 70), 3, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
