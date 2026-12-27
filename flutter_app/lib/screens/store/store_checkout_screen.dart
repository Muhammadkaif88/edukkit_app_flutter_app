import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';
import '../../models/course_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/entitlement_provider.dart';
import '../../services/api_service.dart';
import '../auth/login_screen.dart';
import 'models/store_models.dart';
import 'controllers/store_controller.dart';
import 'services/delivery_fee_service.dart';
import 'services/cashfree_payment_service.dart';
import 'payment_status_poller_screen.dart';
import 'store_add_edit_address_screen.dart';
import 'store_payment_status_screen.dart';
import 'store_saved_addresses_screen.dart';

/// Unified Checkout Screen for Paid Courses and Physical DIY Kits via Cashfree.
class StoreCheckoutScreen extends StatefulWidget {
  final StoreProduct? directBuyProduct;
  final int directBuyQuantity;
  final CourseModel? courseToBuy;

  const StoreCheckoutScreen({
    super.key,
    this.directBuyProduct,
    this.directBuyQuantity = 1,
    this.courseToBuy,
  });

  @override
  State<StoreCheckoutScreen> createState() => _StoreCheckoutScreenState();
}

class _StoreCheckoutScreenState extends State<StoreCheckoutScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _phoneController = TextEditingController();

  StoreAddress? _selectedStoreAddress;
  String _selectedAddress = '';
  bool _isLoadingAddress = false;
  bool _isProcessing = false;
  String _processingMessage = 'Preparing secure Cashfree payment...';

  bool get _isDigitalCourse => widget.courseToBuy != null;

  @override
  void initState() {
    super.initState();
    if (!_isDigitalCourse) {
      _loadAddress();
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadAddress() async {
    final localDefault = StoreController.instance.defaultAddress;
    if (localDefault != null) {
      _applyAddress(localDefault);
      return;
    }

    setState(() => _isLoadingAddress = true);
    try {
      final rows = await _apiService.getUserAddresses();
      if (mounted && rows.isNotEmpty) {
        final r = rows.first;
        final addr = StoreAddress(
          id: r['id'].toString(),
          userId: r['user_id']?.toString() ?? '',
          label: r['label']?.toString() ?? 'Home',
          fullName: r['full_name']?.toString() ?? '',
          phone: r['phone']?.toString() ?? '',
          addressLine1: r['address_line1']?.toString() ?? '',
          addressLine2: r['address_line2']?.toString(),
          landmark: r['landmark']?.toString(),
          city: r['city']?.toString() ?? '',
          state: r['state']?.toString() ?? '',
          postalCode: r['postal_code']?.toString() ?? '',
          country: r['country']?.toString() ?? 'India',
          isDefault: r['is_default'] == true,
        );
        _applyAddress(addr);
      }
    } catch (e) {
      debugPrint('[StoreCheckoutScreen] Failed to load saved address: $e');
    } finally {
      if (mounted) setState(() => _isLoadingAddress = false);
    }
  }

  void _applyAddress(StoreAddress addr) {
    setState(() {
      _selectedStoreAddress = addr;
      _selectedAddress =
          '${addr.fullName} (${addr.displayLabel})\n${addr.formattedFullAddress}\nPhone: ${addr.phone}';
    });
  }

  double get _subtotal {
    if (_isDigitalCourse) {
      return widget.courseToBuy!.price;
    }
    if (widget.directBuyProduct != null) {
      return widget.directBuyProduct!.price * widget.directBuyQuantity;
    }
    return StoreController.instance.cartSubtotal;
  }

  bool get _hasElectronics {
    if (_isDigitalCourse) return false;
    if (widget.directBuyProduct != null) {
      return !widget.directBuyProduct!.isDIYKit;
    }
    return StoreController.instance.cartItems.any((i) => !i.product.isDIYKit);
  }

  DeliveryFeeResult get _feeResult {
    if (_isDigitalCourse) {
      return const DeliveryFeeResult(
        amount: 0.0,
        region: 'Digital Course',
        rule: 'DIGITAL_INSTANT',
        isValid: true,
      );
    }
    if (!_hasElectronics) {
      // Physical DIY Kits have free courier delivery across India, but still require valid address!
      final base = DeliveryFeeService.calculate(_selectedStoreAddress);
      return DeliveryFeeResult(
        amount: 0.0,
        region: base.region,
        rule: 'FREE_DIY_KIT_DELIVERY',
        isValid: base.isValid,
        errorMessage: base.errorMessage,
      );
    }
    return DeliveryFeeService.calculate(_selectedStoreAddress);
  }

  double get _delivery => _feeResult.amount;

  double get _discount => 0.0;

  double get _total => (_subtotal + _delivery - _discount).clamp(0.0, double.infinity);

  Future<void> _handlePlaceOrder() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isAuthenticated) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      if (!mounted || !Provider.of<AuthProvider>(context, listen: false).isAuthenticated) {
        return;
      }
    }

    String customerPhone = '';
    if (_isDigitalCourse) {
      customerPhone = _phoneController.text.replaceAll(RegExp(r'\D'), '');
      if (customerPhone.length < 10) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please enter a valid 10-digit mobile number for Cashfree receipt.',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
            ),
            backgroundColor: const Color(0xFFE11D48),
          ),
        );
        return;
      }
    } else {
      if (_selectedStoreAddress == null || !_feeResult.isValid) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _feeResult.errorMessage ?? 'Please add your courier delivery address.',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
            ),
            backgroundColor: const Color(0xFFE11D48),
            action: SnackBarAction(
              label: 'Add Address',
              textColor: Colors.white,
              onPressed: _showChangeAddressDialog,
            ),
          ),
        );
        return;
      }
      customerPhone = _selectedStoreAddress!.phone;
    }

    setState(() {
      _isProcessing = true;
      _processingMessage = 'Creating Cashfree order...';
    });

    try {
      final activeAuth = Provider.of<AuthProvider>(context, listen: false);
      final customerName = _isDigitalCourse
          ? (activeAuth.userName.trim().isNotEmpty && activeAuth.userName != 'Guest'
              ? activeAuth.userName
              : 'Edukkit Student')
          : _selectedStoreAddress!.fullName;
      final customerEmail = activeAuth.userEmail ?? 'student@edukkit.com';

      late final Map<String, dynamic> sessionData;
      if (_isDigitalCourse) {
        sessionData = await CashfreePaymentService.createCoursePaymentSession(
          course: widget.courseToBuy!,
          customerName: customerName,
          customerEmail: customerEmail,
          customerPhone: customerPhone,
        );
      } else {
        final items = widget.directBuyProduct != null
            ? [
                StoreCartItem(
                  product: widget.directBuyProduct!,
                  quantity: widget.directBuyQuantity,
                )
              ]
            : StoreController.instance.cartItems;

        sessionData = await CashfreePaymentService.createPaymentSession(
          userId: activeAuth.effectiveUserId,
          customerName: customerName,
          customerEmail: customerEmail,
          customerPhone: customerPhone,
          shippingAddress: _selectedStoreAddress!,
          items: items,
        );
      }

      if (!mounted) return;

      final orderId = sessionData['order_id']?.toString() ?? '';
      final paymentRequired = sessionData['payment_required'] != false &&
          sessionData['is_free'] != true;

      if (!paymentRequired) {
        setState(() => _isProcessing = false);
        context.read<EntitlementProvider>().refreshAfterPurchase();
        StoreController.instance.loadMyOrders();
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => StorePaymentStatusScreen(
              orderId: orderId,
              paymentStatus: PaymentStatus.paid,
              amount: 0.0,
            ),
          ),
        );
        return;
      }

      final paymentLink = sessionData['payment_link']?.toString();
      final paymentSessionId = sessionData['payment_session_id']?.toString() ?? '';
      final env = sessionData['environment']?.toString() ?? 'sandbox';

      setState(() {
        _processingMessage = 'Opening Cashfree checkout...';
      });

      await CashfreePaymentService.launchHostedCheckout(
        paymentLink: paymentLink,
        paymentSessionId: paymentSessionId,
        environment: env,
      );

      if (!mounted) return;
      setState(() => _isProcessing = false);

      // Move to poller so when user completes payment in Cashfree & returns,
      // backend verifies payment and unlocks course / confirms DIY kit order.
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentStatusPollerScreen(
            orderId: orderId,
            expectedAmount: (sessionData['total_payable'] as num?)?.toDouble() ?? _total,
            onRetry: () => Navigator.pop(context),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Payment error: $e',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
          ),
          backgroundColor: const Color(0xFFE11D48),
        ),
      );
    }
  }

  void _showChangeAddressDialog() async {
    if (StoreController.instance.addresses.isEmpty && _selectedStoreAddress == null) {
      final created = await Navigator.push<StoreAddress>(
        context,
        MaterialPageRoute(
          builder: (_) => const StoreAddEditAddressScreen(),
        ),
      );
      if (created != null && mounted) {
        _saveAddressToSupabase(created);
        _applyAddress(created);
      } else {
        _loadAddress();
      }
      return;
    }

    final result = await Navigator.push<StoreAddress>(
      context,
      MaterialPageRoute(
        builder: (_) => StoreSavedAddressesScreen(
          isSelectionMode: true,
          selectedAddressId: _selectedStoreAddress?.id,
          onSelectAddress: (addr) {
            _saveAddressToSupabase(addr);
            _applyAddress(addr);
          },
        ),
      ),
    );

    if (result != null && mounted) {
      _saveAddressToSupabase(result);
      _applyAddress(result);
    } else if (StoreController.instance.defaultAddress != null && mounted) {
      _applyAddress(StoreController.instance.defaultAddress!);
    }
  }

  Future<void> _saveAddressToSupabase(StoreAddress addr) async {
    await _apiService.saveUserAddress({
      'label': addr.label,
      'full_name': addr.fullName,
      'phone': addr.phone,
      'address_line1': addr.addressLine1,
      'address_line2': addr.addressLine2,
      'landmark': addr.landmark,
      'city': addr.city,
      'state': addr.state,
      'postal_code': addr.postalCode,
      'country': addr.country,
      'is_default': addr.isDefault,
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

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
          _isDigitalCourse ? 'Course Checkout' : 'DIY Kit Checkout',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: context.textPrimary,
          ),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── 1. Order Item Summary (for Course or Direct Kit) ──
            if (_isDigitalCourse)
              _buildSectionCard(
                context: context,
                title: 'Selected Course',
                icon: Icons.school_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.courseToBuy!.title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Full video classes unlock immediately after Cashfree payment.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      decoration: InputDecoration(
                        labelText: 'Mobile Number (for Cashfree receipt)',
                        hintText: '10-digit mobile number',
                        counterText: '',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              if (widget.directBuyProduct != null) ...[
                _buildSectionCard(
                  context: context,
                  title: 'DIY Kit Selected',
                  icon: Icons.build_circle_outlined,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${widget.directBuyProduct!.name} × ${widget.directBuyQuantity}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: context.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        '₹${_subtotal.toInt()}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF5B50EC),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              // ── Courier Delivery Address Card ──
              _buildSectionCard(
                context: context,
                title: 'Courier Delivery Address',
                icon: Icons.location_on_outlined,
                child: _isLoadingAddress
                    ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_selectedStoreAddress == null)
                            Text(
                              'Please add your full courier delivery address (Name, Phone, House/Street, City, State, PIN Code).',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: context.textSecondary,
                                height: 1.45,
                              ),
                            )
                          else
                            Text(
                              _selectedAddress,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: context.textPrimary,
                                height: 1.45,
                              ),
                            ),
                          const SizedBox(height: 10),
                          ElevatedButton.icon(
                            onPressed: _showChangeAddressDialog,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFEEF2FF),
                              foregroundColor: const Color(0xFF4F46E5),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: Icon(
                              _selectedStoreAddress == null
                                  ? Icons.add_location_alt_rounded
                                  : Icons.edit_location_alt_rounded,
                              size: 16,
                            ),
                            label: Text(
                              _selectedStoreAddress == null
                                  ? 'Add Delivery Address'
                                  : 'Change Address',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ],

            const SizedBox(height: 16),

            // ── 2. Payment Method Card (Cashfree Payment Gateway) ──
            _buildSectionCard(
              context: context,
              title: 'Payment Method',
              icon: Icons.payment_rounded,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? context.surfaceSubtleBg : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFF2563EB).withValues(alpha: 0.35),
                    width: 1.3,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.shield_rounded,
                                  size: 12, color: Colors.white),
                              const SizedBox(width: 4),
                              Text(
                                'cashfree payments',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF2563EB),
                          size: 20,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Pay Online Securely',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'UPI (GPay / PhonePe / Paytm) • Credit / Debit Cards • Net Banking',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: context.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ── 3. Price Breakdown Card ──
            _buildSectionCard(
              context: context,
              title: 'Price Breakdown',
              icon: Icons.receipt_long_rounded,
              child: Column(
                children: [
                  _buildPriceRow(context, 'Items Total', '₹${_subtotal.toInt()}'),
                  if (!_isDigitalCourse) ...[
                    const SizedBox(height: 8),
                    _buildPriceRow(
                      context,
                      'Courier Delivery Fee',
                      _delivery == 0 ? 'FREE' : '₹${_delivery.toInt()}',
                      isGreen: _delivery == 0,
                      subtitle: _delivery == 0
                          ? 'Free delivery on DIY Kits'
                          : (_feeResult.isKerala
                              ? 'Kerala Standard Delivery (₹70)'
                              : 'Outside Kerala Standard Delivery (₹100)'),
                    ),
                  ],
                  if (_discount > 0) ...[
                    const SizedBox(height: 8),
                    _buildPriceRow(
                      context,
                      'Maker Discount',
                      '-₹${_discount.toInt()}',
                      isGreen: true,
                    ),
                  ],
                  Divider(height: 24, color: context.borderColor),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Payable',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: context.textPrimary,
                        ),
                      ),
                      Text(
                        '₹${_total.toInt()}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF5B50EC),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Place Order / Pay Button ──
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isProcessing ? null : _handlePlaceOrder,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5B50EC),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isProcessing
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.2,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              _processingMessage,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.lock_outline_rounded, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'Pay ₹${_total.toInt()} with Cashfree',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                '🔒 Powered by Cashfree Payment Gateway',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: context.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    final isDark = context.isDarkMode;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: const Color(0xFF5B50EC)),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildPriceRow(
    BuildContext context,
    String label,
    String value, {
    bool isGreen = false,
    String? subtitle,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment:
          subtitle != null ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.textSecondary,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: context.textSecondary,
                ),
              ),
            ],
          ],
        ),
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: isGreen ? const Color(0xFF059669) : context.textPrimary,
          ),
        ),
      ],
    );
  }
}
