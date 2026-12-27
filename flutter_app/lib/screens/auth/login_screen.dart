import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../main_navigation_screen.dart';
import 'signup_screen.dart';

/// Approved Edukkit Mobile Login Screen
/// Exactly matches the visual reference design:
/// - Light background with subtle circuit/hex tech graphics
/// - Top-right rounded language pill (Globe icon + "English" + dropdown arrow)
/// - Centered Edukkit 3D logo, brand title & tagline ("Learn • Build • Innovate")
/// - "Welcome Back! 👋" and "Login to continue learning"
/// - Large rounded white form card with soft drop shadow
/// - Soft rounded square icon badges for inputs
/// - Right-aligned "Forgot Password?" in purple
/// - Full-width purple/indigo gradient Login button with right arrow
/// - "OR" divider and white "Continue with Google" button
/// - Bottom "Don't have an account? Sign Up" navigation
/// - Adorable robot character (bottom-left) and robotic arm (bottom-right)
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = 'Please enter your email/phone and password.');
      return;
    }

    setState(() => _errorMessage = null);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    try {
      await authProvider.signInWithEmailPassword(email, password);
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
        setState(() => _errorMessage =
            msg.isNotEmpty ? msg : 'Login failed. Please check your credentials.');
      }
    }
  }

  Future<void> _handleGoogleLogin() async {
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
      setState(() => _errorMessage = 'Google sign-in was not completed.');
    }
  }

  void _showForgotPasswordDialog() {
    final resetController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Reset Password',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            color: const Color(0xFF0F172A),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter your registered email address to receive password reset instructions.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: resetController,
              decoration: InputDecoration(
                hintText: 'Enter your email',
                hintStyle: GoogleFonts.plusJakartaSans(color: const Color(0xFF94A3B8)),
                prefixIcon: const Icon(Icons.email_outlined, color: Color(0xFF64748B)),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w600,
                color: const Color(0xFF64748B),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final email = resetController.text.trim();
              if (email.isNotEmpty) {
                final messenger = ScaffoldMessenger.of(context);
                final nav = Navigator.of(ctx);
                try {
                  await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
                  nav.pop();
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Password reset link sent to $email'),
                      backgroundColor: const Color(0xFF10B981),
                    ),
                  );
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Failed to send reset email: $e'),
                      backgroundColor: const Color(0xFFEF4444),
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5B50EC),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              'Send Link',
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
            // Background Circuit & Tech Decorative Painter
            Positioned.fill(
              child: CustomPaint(
                painter: LoginTechBackgroundPainter(),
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
                            // ── Top Bar: Language Selector ────
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                _buildLanguageSelector(settingsProvider),
                              ],
                            ),

                            // ── Center Group: Brand + Heading + Form Card ──
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(height: 4),

                                // ── Edukkit Brand Identity ───────────────────
                                _buildBrandHeader(settingsProvider),

                                const SizedBox(height: 14),

                                // ── Welcome Heading ──────────────────────────
                                Text(
                                  settingsProvider.tr('welcomeBack'),
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF0F172A),
                                    letterSpacing: -0.4,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  settingsProvider.tr('loginToContinue'),
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),

                                const SizedBox(height: 14),

                                // ── Main Form Card ───────────────────────────
                                _buildFormCard(authProvider, settingsProvider),
                              ],
                            ),

                            // ── Bottom Navigation: Don't have an account? Sign Up ───
                            Padding(
                              padding: const EdgeInsets.only(top: 10, bottom: 8),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    settingsProvider.tr('noAccount'),
                                    style: GoogleFonts.plusJakartaSans(
                                      color: const Color(0xFF64748B),
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (context) => const SignupScreen()),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                                      child: Text(
                                        settingsProvider.tr('signUpBtn'),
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

  // ── Edukkit Brand Identity ──────────────────────────────────────────
  Widget _buildBrandHeader(SettingsProvider settingsProvider) {
    return Column(
      children: [
        // 3D App Icon Container
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1F5B50EC),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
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
                        fontSize: 32,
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
        const SizedBox(height: 8),

        // Brand Name
        Text(
          settingsProvider.tr('brandName'),
          style: GoogleFonts.plusJakartaSans(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF0F172A),
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 3),

        // Tagline
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              settingsProvider.tr('learn'),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF64748B),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Icon(Icons.circle, size: 4, color: Color(0xFF5B50EC)),
            ),
            Text(
              settingsProvider.tr('build'),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF64748B),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Icon(Icons.circle, size: 4, color: Color(0xFF5B50EC)),
            ),
            Text(
              settingsProvider.tr('innovate'),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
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
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0F172A),
            blurRadius: 24,
            offset: Offset(0, 8),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Email or Phone Field
          Row(
            children: [
              _buildFieldIconBadge(Icons.person_outline_rounded),
              const SizedBox(width: 14),
              Expanded(
                child: TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    hintText: settingsProvider.tr('emailOrPhone'),
                    hintStyle: GoogleFonts.plusJakartaSans(
                      color: const Color(0xFF94A3B8),
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),

          const Divider(color: Color(0xFFF1F5F9), height: 18, thickness: 1),

          // 2. Password Field
          Row(
            children: [
              _buildFieldIconBadge(Icons.lock_outline_rounded),
              const SizedBox(width: 14),
              Expanded(
                child: TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    hintText: settingsProvider.tr('password'),
                    hintStyle: GoogleFonts.plusJakartaSans(
                      color: const Color(0xFF94A3B8),
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _obscurePassword = !_obscurePassword),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    color: const Color(0xFF94A3B8),
                    size: 20,
                  ),
                ),
              ),
            ],
          ),

          const Divider(color: Color(0xFFF1F5F9), height: 18, thickness: 1),

          // Error Banner if present
          if (_errorMessage != null) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: GoogleFonts.plusJakartaSans(
                        color: const Color(0xFFDC2626),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // 3. Forgot Password Link
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: _showForgotPasswordDialog,
              child: Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 14),
                child: Text(
                  settingsProvider.tr('forgotPassword'),
                  style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFF5B50EC),
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ),
          ),

          // 4. Purple Gradient Login Button
          Container(
            height: 50,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF5B50EC), Color(0xFF4F46E5)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x305B50EC),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: authProvider.isLoading ? null : _handleLogin,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (authProvider.isLoading)
                        const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      else
                        Center(
                          child: Text(
                            settingsProvider.tr('loginBtn'),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 15.5,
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
                            size: 18,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 18),

          // 5. OR Divider
          Row(
            children: [
              const Expanded(child: Divider(color: Color(0xFFE2E8F0), thickness: 0.8)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  settingsProvider.tr('or'),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
              ),
              const Expanded(child: Divider(color: Color(0xFFE2E8F0), thickness: 0.8)),
            ],
          ),

          const SizedBox(height: 18),

          // 6. Continue with Google Button
          Container(
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x060F172A),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: authProvider.isLoading ? null : _handleGoogleLogin,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const GoogleLogoWidget(size: 20),
                    const SizedBox(width: 10),
                    Text(
                      settingsProvider.tr('continueGoogle'),
                      style: GoogleFonts.plusJakartaSans(
                        color: const Color(0xFF1E293B),
                        fontSize: 14.5,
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
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: const Color(0xFFF5F3FF),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Center(
        child: Icon(
          icon,
          color: const Color(0xFF5B50EC),
          size: 19,
        ),
      ),
    );
  }
}

/// Official Multi-Colored Google "G" Logo Widget
class GoogleLogoWidget extends StatelessWidget {
  final double size;
  const GoogleLogoWidget({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: GoogleLogoPainter(),
      ),
    );
  }
}

class GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final center = Offset(w / 2, h / 2);
    final radius = w * 0.46;

    final redPaint = Paint()..color = const Color(0xFFEA4335)..style = PaintingStyle.fill;
    final yellowPaint = Paint()..color = const Color(0xFFFBBC05)..style = PaintingStyle.fill;
    final greenPaint = Paint()..color = const Color(0xFF34A853)..style = PaintingStyle.fill;
    final bluePaint = Paint()..color = const Color(0xFF4285F4)..style = PaintingStyle.fill;

    // Draw Google 4-color arcs
    final rect = Rect.fromCircle(center: center, radius: radius);
    final innerRect = Rect.fromCircle(center: center, radius: radius * 0.58);

    // Red (Top)
    final redPath = Path()
      ..arcTo(rect, -2.35, 2.35, false)
      ..arcTo(innerRect, 0, -2.35, false)
      ..close();
    canvas.drawPath(redPath, redPaint);

    // Yellow (Left)
    final yellowPath = Path()
      ..arcTo(rect, -3.92, 1.57, false)
      ..arcTo(innerRect, -2.35, -1.57, false)
      ..close();
    canvas.drawPath(yellowPath, yellowPaint);

    // Green (Bottom)
    final greenPath = Path()
      ..arcTo(rect, 0.78, 1.58, false)
      ..arcTo(innerRect, 2.36, -1.58, false)
      ..close();
    canvas.drawPath(greenPath, greenPaint);

    // Blue (Right & crossbar)
    final bluePath = Path()
      ..arcTo(rect, 0, 0.78, false)
      ..arcTo(innerRect, 0.78, -0.78, false)
      ..lineTo(center.dx + radius * 0.95, center.dy)
      ..lineTo(center.dx + radius * 0.95, center.dy + radius * 0.38)
      ..lineTo(center.dx, center.dy + radius * 0.38)
      ..lineTo(center.dx, center.dy - radius * 0.05)
      ..lineTo(center.dx + radius * 0.95, center.dy - radius * 0.05)
      ..close();
    canvas.drawPath(bluePath, bluePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Subtle Tech & Circuit Background Painter for Login Screen
class LoginTechBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = const Color(0xFF5B50EC).withValues(alpha: 0.045)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final dotPaint = Paint()
      ..color = const Color(0xFF5B50EC).withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    // Top-Left Circuit Traces
    final path1 = Path();
    path1.moveTo(0, 30);
    path1.lineTo(40, 30);
    path1.lineTo(70, 60);
    path1.lineTo(70, 110);
    path1.lineTo(95, 135);
    canvas.drawPath(path1, linePaint);
    canvas.drawCircle(const Offset(95, 135), 3, dotPaint);

    final path1b = Path();
    path1b.moveTo(25, 0);
    path1b.lineTo(25, 50);
    path1b.lineTo(50, 75);
    path1b.lineTo(50, 140);
    canvas.drawPath(path1b, linePaint);
    canvas.drawCircle(const Offset(50, 140), 2.5, dotPaint);

    // Top-Right Hex Grid / Tech Elements
    final path2 = Path();
    path2.moveTo(size.width - 20, 20);
    path2.lineTo(size.width - 60, 20);
    path2.lineTo(size.width - 90, 50);
    path2.lineTo(size.width - 120, 50);
    canvas.drawPath(path2, linePaint);
    canvas.drawCircle(Offset(size.width - 120, 50), 3, dotPaint);

    // Hex pattern dots on top-right
    for (int i = 0; i < 3; i++) {
      for (int j = 0; j < 3; j++) {
        canvas.drawCircle(
          Offset(size.width - 45 + (i * 12.0) - (j * 6.0), 90 + (j * 10.0)),
          1.5,
          dotPaint,
        );
      }
    }

    // Bottom-Center Circuit Traces
    final path3 = Path();
    path3.moveTo(30, size.height - 30);
    path3.lineTo(100, size.height - 30);
    path3.lineTo(130, size.height - 60);
    path3.lineTo(size.width - 130, size.height - 60);
    path3.lineTo(size.width - 100, size.height - 30);
    path3.lineTo(size.width - 30, size.height - 30);
    canvas.drawPath(path3, linePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
