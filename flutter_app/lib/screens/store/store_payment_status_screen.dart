import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/core.dart';
import 'models/store_models.dart';
import 'store_order_detail_screen.dart';

/// Screen displayed after Cashfree payment flow to communicate the authoritative status
class StorePaymentStatusScreen extends StatelessWidget {
  final StoreOrder? order;
  final PaymentStatus? paymentStatus;
  final bool? isSuccess;
  final String? orderId;
  final String? cfPaymentId;
  final double? amount;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final VoidCallback? onBackToCheckout;

  const StorePaymentStatusScreen({
    super.key,
    this.order,
    this.paymentStatus,
    this.isSuccess,
    this.orderId,
    this.cfPaymentId,
    this.amount,
    this.errorMessage,
    this.onRetry,
    this.onBackToCheckout,
  });

  PaymentStatus get _resolvedStatus {
    if (paymentStatus != null) return paymentStatus!;
    if (isSuccess == true) return PaymentStatus.paid;
    return PaymentStatus.failed;
  }

  @override
  Widget build(BuildContext context) {
    switch (_resolvedStatus) {
      case PaymentStatus.paid:
        return _buildSuccessScreen(context);
      case PaymentStatus.processing:
      case PaymentStatus.pending:
        return _buildPendingScreen(context);
      case PaymentStatus.failed:
      case PaymentStatus.expired:
        return _buildFailedScreen(context);
      case PaymentStatus.cancelled:
        return _buildCancelledScreen(context);
    }
  }

  // ── 1. Payment Success Screen ──
  Widget _buildSuccessScreen(BuildContext context) {
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0x25059669) : const Color(0xFFECFDF5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF059669),
                  size: 58,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Payment Successful 🎉',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your hardware order has been confirmed and paid via Cashfree.',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  color: context.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 24),

              // Order Summary Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.cardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: context.borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: isDark ? const Color(0x28000000) : const Color(0x04000000),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildRow(context, 'Order ID', order?.id ?? orderId ?? 'ORD_NEW', isBold: true),
                    const SizedBox(height: 10),
                    _buildRow(context, 'Payment Ref', order?.cashfreePaymentId ?? cfPaymentId ?? 'CF_PAY_VERIFIED'),
                    const SizedBox(height: 10),
                    _buildRow(context, 'Delivery Region', order?.deliveryRegion ?? 'Kerala Standard'),
                    const SizedBox(height: 10),
                    _buildRow(context, 'Delivery Fee', '₹${(order?.delivery ?? 70.0).toInt()}'),
                    Divider(height: 24, color: context.borderColor),
                    _buildRow(context, 'Total Paid', '₹${(order?.total ?? amount ?? 0.0).toInt()}', isPrimary: true),
                  ],
                ),
              ),

              const Spacer(),

              // Action Buttons
              if (order != null)
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StoreOrderDetailScreen(order: order!),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5B50EC),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'View Order Details',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
                child: Text(
                  'Continue Shopping',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: context.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── 2. Payment Pending / Verification Screen ──
  Widget _buildPendingScreen(BuildContext context) {
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0x30D97706) : const Color(0xFFFEF3C7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.hourglass_top_rounded,
                  color: Color(0xFFD97706),
                  size: 52,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Payment Verification ⏳',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'We are confirming your transaction with Cashfree and your bank. Status will update in My Orders shortly.',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  color: context.textSecondary,
                  height: 1.45,
                ),
              ),
              const Spacer(),
              if (order != null)
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StoreOrderDetailScreen(order: order!),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5B50EC),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Check Order Status',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ── 3. Payment Failed Screen ──
  Widget _buildFailedScreen(BuildContext context) {
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0x30E11D48) : const Color(0xFFFFE4E6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  color: Color(0xFFE11D48),
                  size: 54,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Payment Failed ❌',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                errorMessage ??
                    'We couldn’t complete your payment with the bank. Your order has not been confirmed.',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  color: context.textSecondary,
                  height: 1.45,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: onRetry ?? () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5B50EC),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Try Again',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Back to Checkout',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: context.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── 4. Payment Cancelled Screen ──
  Widget _buildCancelledScreen(BuildContext context) {
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: isDark ? context.surfaceSubtleBg : const Color(0xFFF1F5F9),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.cancel_outlined,
                  color: context.textSecondary,
                  size: 54,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Payment Cancelled',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'You cancelled the payment. Your cart items are preserved and your order is waiting for payment.',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  color: context.textSecondary,
                  height: 1.45,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: onRetry ?? () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5B50EC),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Pay Again',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Back to Checkout',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: context.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(BuildContext context, String label, String value,
      {bool isBold = false, bool isPrimary = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: context.textSecondary,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: isPrimary ? 16 : 13.5,
            fontWeight:
                isPrimary || isBold ? FontWeight.w800 : FontWeight.w600,
            color: isPrimary
                ? const Color(0xFF5B50EC)
                : context.textPrimary,
          ),
        ),
      ],
    );
  }
}

