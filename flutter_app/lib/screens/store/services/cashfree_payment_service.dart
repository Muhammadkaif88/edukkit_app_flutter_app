import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../models/course_model.dart';
import '../../../services/api_service.dart';
import '../../../services/auth_token_store.dart';
import '../models/store_models.dart';
import 'cashfree_web_bridge.dart';

/// Payment Result returned after Cashfree Checkout
class CashfreePaymentResult {
  final PaymentStatus status;
  final String orderId;
  final String? cashfreeOrderId;
  final String? cashfreePaymentId;
  final double amount;
  final String? errorMessage;
  final String? paymentMethod;

  const CashfreePaymentResult({
    required this.status,
    required this.orderId,
    this.cashfreeOrderId,
    this.cashfreePaymentId,
    required this.amount,
    this.errorMessage,
    this.paymentMethod,
  });

  bool get isSuccess => status == PaymentStatus.paid;
  bool get isFailed => status == PaymentStatus.failed;
  bool get isCancelled => status == PaymentStatus.cancelled;
}

/// Cashfree Payment Service powered by Edukkit Backend (`payments.py`).
class CashfreePaymentService {
  /// 1a. Create Cashfree Payment Session for Store / DIY Kit items
  static Future<Map<String, dynamic>> createPaymentSession({
    required String userId,
    required String customerName,
    required String customerEmail,
    required String customerPhone,
    required StoreAddress shippingAddress,
    required List<StoreCartItem> items,
    String? backendUrl,
  }) async {
    final hasSession = await AuthTokenStore.hasActiveSession();
    if (!hasSession) {
      throw Exception('Please sign in before placing the order.');
    }

    final formattedItems = items.map((item) {
      return {
        'product_id': item.product.id,
        'item_id': int.tryParse(item.product.id) ?? item.product.id,
        'item_type': item.product.isDIYKit ? 'diy_kit' : 'electronics',
        'name': item.product.name,
        'unit_price': item.product.price,
        'quantity': item.quantity,
        'total_price': item.totalPrice,
      };
    }).toList();

    final shippingAddressMap = {
      'fullName': shippingAddress.fullName,
      'phone': shippingAddress.phone,
      'addressLine1': shippingAddress.addressLine1,
      'addressLine2': shippingAddress.addressLine2,
      'landmark': shippingAddress.landmark,
      'city': shippingAddress.city,
      'state': shippingAddress.state,
      'postalCode': shippingAddress.postalCode,
      'pincode': shippingAddress.postalCode,
      'country': shippingAddress.country,
    };

    final result = await ApiService().createPaymentOrder(
      customerName: customerName,
      customerEmail: customerEmail,
      customerPhone: customerPhone,
      items: formattedItems,
      shippingAddress: shippingAddressMap,
    );

    if (result['success'] == true && result['order_id'] != null) {
      return result;
    }

    throw Exception(
      result['error']?.toString() ?? 'Failed to start Cashfree payment session.',
    );
  }

  /// 1b. Create Cashfree Payment Session for a Paid Course
  static Future<Map<String, dynamic>> createCoursePaymentSession({
    required CourseModel course,
    required String customerName,
    required String customerEmail,
    required String customerPhone,
  }) async {
    final hasSession = await AuthTokenStore.hasActiveSession();
    if (!hasSession) {
      throw Exception('Please sign in to purchase this course.');
    }

    final parsedCourseId = int.tryParse(course.id) ?? course.id;
    final result = await ApiService().createPaymentOrder(
      customerName: customerName,
      customerEmail: customerEmail,
      customerPhone: customerPhone,
      items: [
        {
          'item_type': 'course',
          'item_id': parsedCourseId,
          'quantity': 1,
        },
      ],
    );

    if (result['success'] == true && result['order_id'] != null) {
      return result;
    }

    throw Exception(
      result['error']?.toString() ?? 'Failed to start Cashfree course payment.',
    );
  }

  /// 2. Authoritative Payment Verification via Supabase Edge Function
  static Future<CashfreePaymentResult> verifyPaymentWithBackend({
    required String orderId,
    required double expectedAmount,
    String? backendUrl,
  }) async {
    try {
      final data = await ApiService().getPaymentStatus(orderId);
      final paymentStatusStr =
          data['payment_status']?.toString().toUpperCase() ?? 'PAYMENT_PENDING';
      final orderStatusStr =
          data['order_status']?.toString().toUpperCase() ?? 'PENDING';
      final isPaid = data['is_paid'] == true ||
          orderStatusStr == 'PAID' ||
          paymentStatusStr == 'PAYMENT_SUCCESS';

      if (isPaid) {
        return CashfreePaymentResult(
          status: PaymentStatus.paid,
          orderId: orderId,
          cashfreeOrderId: data['cashfree_order_id']?.toString(),
          cashfreePaymentId: data['cashfree_payment_id']?.toString(),
          amount: expectedAmount,
          paymentMethod: data['payment_method']?.toString() ?? 'Cashfree Online',
        );
      } else if (paymentStatusStr == 'PAYMENT_FAILED' ||
          orderStatusStr == 'FAILED') {
        return CashfreePaymentResult(
          status: PaymentStatus.failed,
          orderId: orderId,
          cashfreeOrderId: data['cashfree_order_id']?.toString(),
          amount: expectedAmount,
          errorMessage: 'Payment was declined by the bank or gateway.',
        );
      } else if (paymentStatusStr == 'PAYMENT_CANCELLED' ||
          orderStatusStr == 'CANCELLED') {
        return CashfreePaymentResult(
          status: PaymentStatus.cancelled,
          orderId: orderId,
          cashfreeOrderId: data['cashfree_order_id']?.toString(),
          amount: expectedAmount,
          errorMessage: 'Payment was cancelled.',
        );
      }

      return CashfreePaymentResult(
        status: PaymentStatus.pending,
        orderId: orderId,
        cashfreeOrderId: data['cashfree_order_id']?.toString(),
        amount: expectedAmount,
        errorMessage: 'Payment is still pending verification.',
      );
    } catch (e) {
      return CashfreePaymentResult(
        status: PaymentStatus.failed,
        orderId: orderId,
        amount: expectedAmount,
        errorMessage: 'Payment verification failed: $e',
      );
    }
  }

  /// 3. Launch Cashfree Hosted Checkout (Mobile Browser / Custom Tab or Web SDK)
  static Future<bool> launchHostedCheckout({
    required String? paymentLink,
    required String paymentSessionId,
    String environment = 'sandbox',
  }) async {
    if (paymentLink != null && paymentLink.startsWith('http')) {
      final uri = Uri.parse(paymentLink);
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    }

    if (kIsWeb && paymentSessionId.isNotEmpty && !paymentSessionId.startsWith('http')) {
      final mode = environment.toLowerCase().contains('prod') ? 'production' : 'sandbox';
      await launchCashfreeWebCheckout(
        paymentSessionId: paymentSessionId,
        mode: mode,
        redirectTarget: '_modal',
      );
      return true;
    }

    return false;
  }

  /// Legacy convenience wrapper kept for backward compatibility
  static Future<CashfreePaymentResult> openCashfreeCheckout({
    required BuildContext context,
    required String orderId,
    required String cashfreeOrderId,
    required String paymentSessionId,
    String? paymentLink,
    required double amount,
    required String customerName,
    required String customerPhone,
    required String customerEmail,
    String environment = 'sandbox',
  }) async {
    await launchHostedCheckout(
      paymentLink: paymentLink ?? (paymentSessionId.startsWith('http') ? paymentSessionId : null),
      paymentSessionId: paymentSessionId,
      environment: environment,
    );

    return await verifyPaymentWithBackend(
      orderId: orderId,
      expectedAmount: amount,
    );
  }
}
