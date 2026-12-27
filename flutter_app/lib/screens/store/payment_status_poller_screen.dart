import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';
import '../../services/api_service.dart';
import '../../providers/entitlement_provider.dart';
import 'controllers/store_controller.dart';
import 'models/store_models.dart';
import 'store_payment_status_screen.dart';

/// Polls the FastAPI backend for authoritative payment status after Cashfree checkout.
///
/// This is the screen Flutter navigates to after Cashfree checkout completes/exits.
/// It polls GET /api/payments/cashfree/status/{orderId} until a conclusive status
/// is received, then shows the appropriate success/fail/pending screen.
///
/// The backend is the ONLY authority for payment status — this screen never trusts
/// any client-side flags from the Cashfree webview callback.
class PaymentStatusPollerScreen extends StatefulWidget {
  final String orderId;
  final double? expectedAmount;
  final VoidCallback? onRetry;

  const PaymentStatusPollerScreen({
    super.key,
    required this.orderId,
    this.expectedAmount,
    this.onRetry,
  });

  @override
  State<PaymentStatusPollerScreen> createState() => _PaymentStatusPollerScreenState();
}

class _PaymentStatusPollerScreenState extends State<PaymentStatusPollerScreen> {
  final ApiService _apiService = ApiService();
  static const int _maxPolls = 10;
  static const Duration _pollInterval = Duration(seconds: 3);

  int _pollCount = 0;
  bool _isPolling = true;
  PaymentStatus? _resolvedStatus;
  Map<String, dynamic>? _statusData;
  String? _errorMessage;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startPolling();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startPolling() {
    // Poll immediately, then every 3 seconds
    _poll();
    _timer = Timer.periodic(_pollInterval, (_) => _poll());
  }

  Future<void> _poll() async {
    if (!mounted) return;
    if (_pollCount >= _maxPolls) {
      _timer?.cancel();
      setState(() {
        _isPolling = false;
        _resolvedStatus = PaymentStatus.pending;
      });
      return;
    }

    _pollCount++;

    try {
      final data = await _apiService.getPaymentStatus(widget.orderId);
      if (!mounted) return;

      final status = (data['payment_status'] ?? 'UNKNOWN').toString().toUpperCase();
      final orderStatus = (data['order_status'] ?? '').toString().toUpperCase();
      final isPaid = data['is_paid'] == true ||
          status == 'PAYMENT_SUCCESS' ||
          status == 'PAID' ||
          status == 'SUCCESS' ||
          orderStatus == 'PAID';

      if (isPaid) {
        _timer?.cancel();
        // Refresh entitlements and orders after purchase
        if (mounted) {
          context.read<EntitlementProvider>().refreshAfterPurchase();
          StoreController.instance.loadMyOrders();
        }
        setState(() {
          _isPolling = false;
          _resolvedStatus = PaymentStatus.paid;
          _statusData = data;
        });
      } else if (status == 'PAYMENT_FAILED' || status == 'FAILED' || orderStatus == 'FAILED') {
        _timer?.cancel();
        setState(() {
          _isPolling = false;
          _resolvedStatus = PaymentStatus.failed;
          _errorMessage = 'Payment could not be processed. Your money has not been deducted.';
        });
      } else if (status == 'PAYMENT_CANCELLED' || status == 'CANCELLED' || orderStatus == 'CANCELLED') {
        _timer?.cancel();
        setState(() {
          _isPolling = false;
          _resolvedStatus = PaymentStatus.cancelled;
        });
      }
      // PAYMENT_PENDING → keep polling
    } catch (e) {
      debugPrint('[PaymentStatusPoller] Poll error: $e');
      if (_pollCount >= _maxPolls && mounted) {
        _timer?.cancel();
        setState(() {
          _isPolling = false;
          _resolvedStatus = PaymentStatus.pending;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isPolling) {
      return _buildPollingScreen(context);
    }

    // Show resolved status screen
    return StorePaymentStatusScreen(
      orderId: widget.orderId,
      paymentStatus: _resolvedStatus,
      cfPaymentId: _statusData?['cashfree_payment_id'],
      amount: (_statusData?['total_payable'] as num?)?.toDouble() ?? widget.expectedAmount,
      errorMessage: _errorMessage,
      onRetry: widget.onRetry,
    );
  }

  Widget _buildPollingScreen(BuildContext context) {
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0x255B50EC) : const Color(0xFFEDE9FE),
                  shape: BoxShape.circle,
                ),
                child: const Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: Color(0xFF5B50EC),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                'Verifying Payment',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Please wait while we confirm your payment with Cashfree.\nThis usually takes a few seconds.',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  color: context.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Order: ${widget.orderId}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: context.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Check $_pollCount/$_maxPolls...',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  color: context.textSecondary,
                ),
              ),
              const Spacer(),
              Text(
                'Do not close this screen',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: context.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
