import 'package:flutter/material.dart';

/// Stock availability state for e-commerce products
enum StockStatus {
  inStock,
  lowStock,
  outOfStock,
}

/// Order lifecycle status for tracking
enum OrderStatus {
  orderPlaced,
  confirmed,
  packed,
  shipped,
  delivered,
  cancelled,
}

/// Admin-ready Product Model for Edukkit Store
class StoreProduct {
  final String id;
  final String name;
  final String slug;
  final String description;
  final String shortDescription;
  final String categoryId;
  final String categoryName;
  final String brand;
  final List<String> images;
  final double price;
  final double? compareAtPrice;
  final String? discount;
  final int stock;
  final StockStatus stockStatus;
  final double rating;
  final int reviewCount;
  final String? badge;
  final bool isFeatured;
  final bool isBestSeller;
  final bool isNewArrival;
  final bool isDIYKit;
  final int? linkedCourseId;
  final String? difficulty;
  final String? duration;
  final Map<String, String> specifications;
  final List<String> whatsIncluded;
  final String suitableFor;
  final String compatibility;
  final String? whatYouBuild;
  final List<String> skillsLearned;
  final String? recommendedAge;
  final String? tutorialVideoUrl;
  final String? subCategory;

  const StoreProduct({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    required this.shortDescription,
    required this.categoryId,
    required this.categoryName,
    this.brand = 'Edukkit',
    required this.images,
    required this.price,
    this.compareAtPrice,
    this.discount,
    this.stock = 50,
    this.stockStatus = StockStatus.inStock,
    this.rating = 4.8,
    this.reviewCount = 120,
    this.badge,
    this.isFeatured = false,
    this.isBestSeller = false,
    this.isNewArrival = false,
    this.isDIYKit = false,
    this.linkedCourseId,
    this.difficulty,
    this.duration,
    this.specifications = const {},
    this.whatsIncluded = const [],
    this.suitableFor = 'Students, Makers & Hobbyists',
    this.compatibility = 'Arduino, Raspberry Pi, ESP32, STEM Projects',
    this.whatYouBuild,
    this.skillsLearned = const [],
    this.recommendedAge = '10+ Years',
    this.tutorialVideoUrl,
    this.subCategory,
  });

  bool get hasDiscount => compareAtPrice != null && compareAtPrice! > price;
  bool get isAvailable => stockStatus != StockStatus.outOfStock && stock > 0;
  String get buildTime => duration ?? '2–3 Hours';
  String get kitDifficulty => difficulty ?? 'Beginner';

  /// Creates a StoreProduct from the FastAPI backend JSON response.
  factory StoreProduct.fromBackendJson(Map<String, dynamic> json) {
    // Parse images: backend stores as JSON array string or List
    List<String> images = [];
    final rawImages = json['images'];
    if (rawImages is List) {
      images = List<String>.from(rawImages);
    } else if (rawImages is String && rawImages.isNotEmpty) {
      try {
        final decoded = rawImages.replaceAll("'", '"');
        images = List<String>.from(
          (decoded.startsWith('['))
              ? (decoded
                    ..replaceAll('[', '')
                    ..replaceAll(']', ''))
                  .split(',')
                  .map((s) => s.trim().replaceAll('"', ''))
                  .where((s) => s.isNotEmpty)
                  .toList()
              : [rawImages],
        );
      } catch (_) {
        images = rawImages.isNotEmpty ? [rawImages] : [];
      }
    }

    final productType = json['type'] as String? ?? 'diy_kit';
    final stock = (json['stock'] as num?)?.toInt() ?? 0;

    StockStatus stockStatus;
    if (stock <= 0) {
      stockStatus = StockStatus.outOfStock;
    } else if (stock <= 5) {
      stockStatus = StockStatus.lowStock;
    } else {
      stockStatus = StockStatus.inStock;
    }

    final rawCat = (json['category'] as String? ?? '').trim();
    String categoryId = 'electronics';
    String categoryName = rawCat.isNotEmpty ? rawCat : 'Electronics';

    final catLower = rawCat.toLowerCase();
    if (catLower.contains('robot')) {
      categoryId = 'robotics';
      categoryName = 'Robotics';
    } else if (catLower.contains('dev board') || catLower.contains('board')) {
      categoryId = 'boards';
      categoryName = 'Dev Boards';
    } else if (catLower.contains('sensor')) {
      categoryId = 'sensors';
      categoryName = 'Sensors';
    } else if (catLower.contains('motor') || catLower.contains('driver')) {
      categoryId = 'motors_drivers';
      categoryName = 'Motors & Drivers';
    } else if (catLower.contains('module')) {
      categoryId = 'modules';
      categoryName = 'Modules';
    } else if (catLower.contains('diy kit') || productType == 'diy_kit') {
      categoryId = 'diy_kits';
      categoryName = 'DIY Kits';
    } else if (catLower.contains('school')) {
      categoryId = 'school_projects';
      categoryName = 'School Projects';
    } else if (catLower.contains('iot') || catLower.contains('smart')) {
      categoryId = 'iot_smart';
      categoryName = 'IoT & Smart';
    } else if (catLower.contains('tool') || catLower.contains('acc')) {
      categoryId = 'tools_accessories';
      categoryName = 'Tools & Acc.';
    } else if (catLower.contains('3d') || catLower.contains('print')) {
      categoryId = '3d_printing';
      categoryName = '3D Printing';
    } else if (catLower.contains('component')) {
      categoryId = 'components';
      categoryName = 'Components';
    } else if (catLower.contains('course')) {
      categoryId = 'courses';
      categoryName = 'Courses';
    }

    final double price = (json['price'] as num?)?.toDouble() ?? 0.0;
    final double? compareAtPrice = (json['original_price'] as num?)?.toDouble();
    final int? linkedCourseId = (json['linked_course_id'] as num?)?.toInt();

    return StoreProduct(
      id: json['id'].toString(),
      name: json['name'] ?? '',
      slug: (json['name'] ?? '').toString().toLowerCase().replaceAll(' ', '-'),
      description: json['description'] ?? '',
      shortDescription: json['short_description'] ?? json['description'] ?? '',
      categoryId: categoryId,
      categoryName: categoryName,
      images: images,
      price: price,
      compareAtPrice: compareAtPrice,
      stock: stock,
      stockStatus: stockStatus,
      isDIYKit: productType == 'diy_kit' || categoryId == 'diy_kits',
      linkedCourseId: linkedCourseId,
      isBestSeller: json['is_best_seller'] ?? false,
      isNewArrival: json['is_new_arrival'] ?? false,
      isFeatured: json['is_featured'] ?? false,
    );
  }
}

/// Category Model for Shop by Category and Categories Tab
class StoreCategory {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final int productCount;
  final String description;
  final bool isActive;

  const StoreCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.productCount,
    this.description = '',
    this.isActive = true,
  });

  StoreCategory copyWith({
    String? id,
    String? name,
    IconData? icon,
    Color? color,
    Color? bgColor,
    int? productCount,
    String? description,
    bool? isActive,
  }) {
    return StoreCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      bgColor: bgColor ?? this.bgColor,
      productCount: productCount ?? this.productCount,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
    );
  }
}

/// Banner Model for Store Hero Carousel
class StoreBannerItem {
  final String id;
  final String title;
  final String subtitle;
  final String highlightText;
  final String buttonText;
  final String buttonAction;
  final String? imageAsset;
  final List<Color> gradientColors;

  const StoreBannerItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.highlightText,
    this.buttonText = 'Explore Products →',
    this.buttonAction = 'explore',
    this.imageAsset,
    required this.gradientColors,
  });
}

/// Cart Item Model
class StoreCartItem {
  final StoreProduct product;
  int quantity;
  final String? variant;

  StoreCartItem({
    required this.product,
    this.quantity = 1,
    this.variant,
  });

  double get totalPrice => product.price * quantity;
}

/// Payment Status for Cashfree Online Transactions
enum PaymentStatus {
  pending,
  processing,
  paid,
  failed,
  cancelled,
  expired;

  String get displayName {
    switch (this) {
      case PaymentStatus.paid:
        return 'Paid';
      case PaymentStatus.processing:
        return 'Processing';
      case PaymentStatus.pending:
        return 'Payment Pending';
      case PaymentStatus.failed:
        return 'Payment Failed';
      case PaymentStatus.cancelled:
        return 'Cancelled';
      case PaymentStatus.expired:
        return 'Expired';
    }
  }

  Color get displayColor {
    switch (this) {
      case PaymentStatus.paid:
        return const Color(0xFF059669); // Green
      case PaymentStatus.processing:
        return const Color(0xFF0284C7); // Blue
      case PaymentStatus.pending:
        return const Color(0xFFD97706); // Amber
      case PaymentStatus.failed:
      case PaymentStatus.cancelled:
      case PaymentStatus.expired:
        return const Color(0xFFE11D48); // Red
    }
  }
}

/// Order Model for My Orders and Order Details
class StoreOrder {
  final String id;
  final DateTime date;
  final List<StoreCartItem> items;
  final double subtotal;
  final double delivery;
  final double discount;
  final double total;
  final OrderStatus status;
  final PaymentStatus paymentStatus;
  final String shippingAddress;
  final String paymentMethod;
  final String trackingNumber;
  final String deliveryRegion;
  final String deliveryFeeRule;
  final String? cashfreeOrderId;
  final String? cashfreePaymentId;
  final String? paymentSessionId;
  final int paymentAttemptCount;

  const StoreOrder({
    required this.id,
    required this.date,
    required this.items,
    required this.subtotal,
    this.delivery = 70.0,
    this.discount = 0.0,
    required this.total,
    required this.status,
    this.paymentStatus = PaymentStatus.paid,
    this.shippingAddress = '221B Baker Street, Kozhikode, Kerala 673001',
    this.paymentMethod = 'Cashfree / UPI Online',
    this.trackingNumber = 'EDK-TRK-984201',
    this.deliveryRegion = 'Kerala',
    this.deliveryFeeRule = 'KERALA_STANDARD',
    this.cashfreeOrderId,
    this.cashfreePaymentId,
    this.paymentSessionId,
    this.paymentAttemptCount = 1,
  });

  bool get isPaid => paymentStatus == PaymentStatus.paid;

  StoreOrder copyWith({
    String? id,
    DateTime? date,
    List<StoreCartItem>? items,
    double? subtotal,
    double? delivery,
    double? discount,
    double? total,
    OrderStatus? status,
    PaymentStatus? paymentStatus,
    String? shippingAddress,
    String? paymentMethod,
    String? trackingNumber,
    String? deliveryRegion,
    String? deliveryFeeRule,
    String? cashfreeOrderId,
    String? cashfreePaymentId,
    String? paymentSessionId,
    int? paymentAttemptCount,
  }) {
    return StoreOrder(
      id: id ?? this.id,
      date: date ?? this.date,
      items: items ?? this.items,
      subtotal: subtotal ?? this.subtotal,
      delivery: delivery ?? this.delivery,
      discount: discount ?? this.discount,
      total: total ?? this.total,
      status: status ?? this.status,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      shippingAddress: shippingAddress ?? this.shippingAddress,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      deliveryRegion: deliveryRegion ?? this.deliveryRegion,
      deliveryFeeRule: deliveryFeeRule ?? this.deliveryFeeRule,
      cashfreeOrderId: cashfreeOrderId ?? this.cashfreeOrderId,
      cashfreePaymentId: cashfreePaymentId ?? this.cashfreePaymentId,
      paymentSessionId: paymentSessionId ?? this.paymentSessionId,
      paymentAttemptCount: paymentAttemptCount ?? this.paymentAttemptCount,
    );
  }

  String get statusText {
    switch (status) {
      case OrderStatus.orderPlaced:
        return 'Order Placed';
      case OrderStatus.confirmed:
        return 'Processing';
      case OrderStatus.packed:
        return 'Packed';
      case OrderStatus.shipped:
        return 'Shipped';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  Color get statusColor {
    switch (status) {
      case OrderStatus.delivered:
        return const Color(0xFF059669); // Green
      case OrderStatus.shipped:
        return const Color(0xFF0284C7); // Blue
      case OrderStatus.packed:
      case OrderStatus.confirmed:
      case OrderStatus.orderPlaced:
        return const Color(0xFFD97706); // Amber / Orange
      case OrderStatus.cancelled:
        return const Color(0xFFE11D48); // Red
    }
  }

  factory StoreOrder.fromBackendJson(Map<String, dynamic> json) {
    final rawId = json['order_id'] ?? json['id'] ?? 'EDK-UNKNOWN';
    final id = rawId.toString();

    DateTime orderDate = DateTime.now();
    if (json['created_at'] != null) {
      orderDate = DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now();
    }

    // Parse items
    List<StoreCartItem> itemsList = [];
    final rawItems = json['items'];
    if (rawItems is List) {
      for (final itemJson in rawItems) {
        if (itemJson is Map) {
          final itemMap = Map<String, dynamic>.from(itemJson);
          final pId = (itemMap['product_id'] ?? itemMap['item_id'] ?? '0').toString();
          final pName = itemMap['name'] ?? itemMap['name_snapshot'] ?? 'Edukkit Product';
          final pPrice = (itemMap['unit_price'] ?? itemMap['price'] ?? 0.0) is num
              ? (itemMap['unit_price'] ?? itemMap['price'] as num).toDouble()
              : double.tryParse((itemMap['unit_price'] ?? itemMap['price'] ?? '0').toString()) ?? 0.0;
          final pQty = (itemMap['quantity'] as num?)?.toInt() ?? 1;
          final itemType = itemMap['item_type']?.toString() ?? 'diy_kit';

          final product = StoreProduct(
            id: pId,
            name: pName,
            slug: pName.toLowerCase().replaceAll(' ', '-'),
            description: pName,
            shortDescription: pName,
            categoryId: itemType == 'course' ? 'courses' : 'diy_kits',
            categoryName: itemType == 'course' ? 'Courses' : 'DIY Kits',
            brand: 'Edukkit',
            images: [],
            price: pPrice,
            stock: 100,
            stockStatus: StockStatus.inStock,
            rating: 4.9,
            reviewCount: 12,
          );

          itemsList.add(StoreCartItem(product: product, quantity: pQty));
        }
      }
    }

    final subtotal = (json['items_total'] as num?)?.toDouble() ??
        (json['subtotal'] as num?)?.toDouble() ??
        0.0;
    final delivery = (json['delivery_fee'] as num?)?.toDouble() ??
        (json['delivery'] as num?)?.toDouble() ??
        0.0;
    final discount = (json['discount_amount'] as num?)?.toDouble() ??
        (json['discount'] as num?)?.toDouble() ??
        0.0;
    final total = (json['total_payable'] as num?)?.toDouble() ??
        (json['total'] as num?)?.toDouble() ??
        (subtotal + delivery - discount);

    // Map OrderStatus
    final rawOrderStatus = (json['order_status'] ?? '').toString().toUpperCase();
    OrderStatus status = OrderStatus.orderPlaced;
    if (rawOrderStatus == 'DELIVERED') {
      status = OrderStatus.delivered;
    } else if (rawOrderStatus == 'SHIPPED') {
      status = OrderStatus.shipped;
    } else if (rawOrderStatus == 'PACKED') {
      status = OrderStatus.packed;
    } else if (rawOrderStatus == 'CONFIRMED' || rawOrderStatus == 'PROCESSING' || rawOrderStatus == 'PAID') {
      status = OrderStatus.confirmed;
    } else if (rawOrderStatus == 'CANCELLED') {
      status = OrderStatus.cancelled;
    } else {
      status = OrderStatus.orderPlaced;
    }

    // Map PaymentStatus
    final rawPayStatus = (json['payment_status'] ?? '').toString().toUpperCase();
    PaymentStatus paymentStatus = PaymentStatus.pending;
    if (rawPayStatus == 'PAYMENT_SUCCESS' || rawPayStatus == 'PAID' || rawPayStatus == 'SUCCESS') {
      paymentStatus = PaymentStatus.paid;
    } else if (rawPayStatus == 'PAYMENT_FAILED' || rawPayStatus == 'FAILED') {
      paymentStatus = PaymentStatus.failed;
    } else if (rawPayStatus == 'PAYMENT_CANCELLED' || rawPayStatus == 'CANCELLED') {
      paymentStatus = PaymentStatus.cancelled;
    } else if (rawPayStatus == 'PAYMENT_PROCESSING' || rawPayStatus == 'PROCESSING') {
      paymentStatus = PaymentStatus.processing;
    }

    // Shipping address
    String formattedAddress = '';
    final rawAddr = json['shipping_address'];
    if (rawAddr is Map) {
      final name = rawAddr['fullName'] ?? rawAddr['full_name'] ?? '';
      final phone = rawAddr['phone'] ?? '';
      final line1 = rawAddr['addressLine1'] ?? rawAddr['address_line1'] ?? '';
      final line2 = rawAddr['addressLine2'] ?? rawAddr['address_line2'] ?? '';
      final city = rawAddr['city'] ?? '';
      final state = rawAddr['state'] ?? '';
      final pin = rawAddr['postalCode'] ?? rawAddr['postal_code'] ?? '';
      formattedAddress = [
        if (name.isNotEmpty) name,
        if (phone.isNotEmpty) 'Phone: $phone',
        if (line1.isNotEmpty) line1,
        if (line2.isNotEmpty) line2,
        if (city.isNotEmpty && state.isNotEmpty) '$city, $state $pin',
      ].join('\n');
    } else if (rawAddr is String && rawAddr.isNotEmpty) {
      formattedAddress = rawAddr;
    }

    final rawTrk = json['tracking_number']?.toString();
    final fallbackDigits = id.replaceAll(RegExp(r'[^0-9]'), '');
    final fallbackTrk = fallbackDigits.isNotEmpty
        ? 'EDK-TRK-${fallbackDigits.length >= 7 ? fallbackDigits.substring(fallbackDigits.length - 7) : fallbackDigits.padLeft(7, '0')}'
        : 'EDK-TRK-PENDING';

    return StoreOrder(
      id: id,
      date: orderDate,
      items: itemsList,
      subtotal: subtotal,
      delivery: delivery,
      discount: discount,
      total: total,
      status: status,
      paymentStatus: paymentStatus,
      shippingAddress: formattedAddress.isNotEmpty
          ? formattedAddress
          : 'Delivery Address Provided',
      paymentMethod: json['payment_method']?.toString() ?? 'Cashfree Online',
      trackingNumber: (rawTrk != null && rawTrk.isNotEmpty) ? rawTrk : fallbackTrk,
      deliveryRegion: json['delivery_region']?.toString() ?? 'Kerala',
      deliveryFeeRule: json['delivery_fee_rule']?.toString() ?? 'STANDARD',
      cashfreeOrderId: json['cashfree_order_id']?.toString(),
      cashfreePaymentId: json['cashfree_payment_id']?.toString(),
    );
  }
}

/// Delivery Address Model for Saved Addresses and Checkout
class StoreAddress {
  final String id;
  final String userId;
  final String label; // 'Home', 'Work', 'Office', 'Hostel', 'Parents', 'Other'
  final String? customLabel;
  final String fullName;
  final String phone;
  final String addressLine1;
  final String? addressLine2;
  final String? landmark;
  final String city;
  final String state;
  final String postalCode;
  final String country;
  final bool isDefault;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const StoreAddress({
    required this.id,
    this.userId = 'user_current',
    this.label = 'Home',
    this.customLabel,
    required this.fullName,
    required this.phone,
    required this.addressLine1,
    this.addressLine2,
    this.landmark,
    required this.city,
    required this.state,
    required this.postalCode,
    this.country = 'India',
    this.isDefault = false,
    this.createdAt,
    this.updatedAt,
  });

  String get displayLabel =>
      (label == 'Other' && (customLabel?.isNotEmpty ?? false))
          ? customLabel!
          : label;

  String get formattedFullAddress {
    final buffer = StringBuffer();
    buffer.write(addressLine1);
    if (addressLine2 != null && addressLine2!.trim().isNotEmpty) {
      buffer.write(', ');
      buffer.write(addressLine2);
    }
    if (landmark != null && landmark!.trim().isNotEmpty) {
      buffer.write(' (Near ');
      buffer.write(landmark);
      buffer.write(')');
    }
    buffer.write(', ');
    buffer.write(city);
    buffer.write(', ');
    buffer.write(state);
    buffer.write(' - ');
    buffer.write(postalCode);
    buffer.write(', ');
    buffer.write(country);
    return buffer.toString();
  }

  StoreAddress copyWith({
    String? id,
    String? userId,
    String? label,
    String? customLabel,
    String? fullName,
    String? phone,
    String? addressLine1,
    String? addressLine2,
    String? landmark,
    String? city,
    String? state,
    String? postalCode,
    String? country,
    bool? isDefault,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return StoreAddress(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      label: label ?? this.label,
      customLabel: customLabel ?? this.customLabel,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      addressLine1: addressLine1 ?? this.addressLine1,
      addressLine2: addressLine2 ?? this.addressLine2,
      landmark: landmark ?? this.landmark,
      city: city ?? this.city,
      state: state ?? this.state,
      postalCode: postalCode ?? this.postalCode,
      country: country ?? this.country,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Status of a damaged item claim
enum DamageClaimStatus {
  underReview,
  approved,
  additionalInfoRequired,
  rejected,
  resolved;

  String get label {
    switch (this) {
      case DamageClaimStatus.underReview:
        return 'Under Review';
      case DamageClaimStatus.approved:
        return 'Approved';
      case DamageClaimStatus.additionalInfoRequired:
        return 'Additional Info Required';
      case DamageClaimStatus.rejected:
        return 'Rejected';
      case DamageClaimStatus.resolved:
        return 'Resolved';
    }
  }

  Color get color {
    switch (this) {
      case DamageClaimStatus.underReview:
        return const Color(0xFFD97706); // Amber
      case DamageClaimStatus.approved:
        return const Color(0xFF059669); // Emerald Green
      case DamageClaimStatus.additionalInfoRequired:
        return const Color(0xFF0284C7); // Sky Blue
      case DamageClaimStatus.rejected:
        return const Color(0xFFDC2626); // Red
      case DamageClaimStatus.resolved:
        return const Color(0xFF7C3AED); // Purple
    }
  }

  Color get bgColor {
    switch (this) {
      case DamageClaimStatus.underReview:
        return const Color(0xFFFEF3C7);
      case DamageClaimStatus.approved:
        return const Color(0xFFD1FAE5);
      case DamageClaimStatus.additionalInfoRequired:
        return const Color(0xFFE0F2FE);
      case DamageClaimStatus.rejected:
        return const Color(0xFFFEE2E2);
      case DamageClaimStatus.resolved:
        return const Color(0xFFEDE9FE);
    }
  }
}

/// Model representing a submitted damaged item report/claim
class StoreDamageClaim {
  final String id;
  final String orderId;
  final String productName;
  final String damageDescription;
  final String? videoPath;
  final String? videoName;
  final int? videoSizeBytes;
  final List<String> photoPaths;
  final String? additionalNotes;
  final DamageClaimStatus status;
  final DateTime submittedAt;
  final String? adminNotes;

  const StoreDamageClaim({
    required this.id,
    required this.orderId,
    required this.productName,
    required this.damageDescription,
    this.videoPath,
    this.videoName,
    this.videoSizeBytes,
    this.photoPaths = const [],
    this.additionalNotes,
    this.status = DamageClaimStatus.underReview,
    required this.submittedAt,
    this.adminNotes,
  });

  StoreDamageClaim copyWith({
    String? id,
    String? orderId,
    String? productName,
    String? damageDescription,
    String? videoPath,
    String? videoName,
    int? videoSizeBytes,
    List<String>? photoPaths,
    String? additionalNotes,
    DamageClaimStatus? status,
    DateTime? submittedAt,
    String? adminNotes,
  }) {
    return StoreDamageClaim(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      productName: productName ?? this.productName,
      damageDescription: damageDescription ?? this.damageDescription,
      videoPath: videoPath ?? this.videoPath,
      videoName: videoName ?? this.videoName,
      videoSizeBytes: videoSizeBytes ?? this.videoSizeBytes,
      photoPaths: photoPaths ?? this.photoPaths,
      additionalNotes: additionalNotes ?? this.additionalNotes,
      status: status ?? this.status,
      submittedAt: submittedAt ?? this.submittedAt,
      adminNotes: adminNotes ?? this.adminNotes,
    );
  }
}

/// Admin-configurable policy & support configuration for Edukkit Store
class StorePolicyConfig {
  /// Damage reporting deadline window in days. If null or 0, fallback copy is shown.
  final int? damageClaimReportingWindowDays;
  final int maxVideoUploadSizeMb;
  final List<String> acceptedVideoFormats;
  final List<String> acceptedImageFormats;
  final String supportEmail;
  final String supportPhone;
  final String supportWhatsapp;
  final String supportWorkingHours;
  final String policyHeadline;
  final bool hasReplacementWarranty;

  const StorePolicyConfig({
    this.damageClaimReportingWindowDays, // null means "as soon as possible after delivery"
    this.maxVideoUploadSizeMb = 50,
    this.acceptedVideoFormats = const ['mp4', 'mov'],
    this.acceptedImageFormats = const ['jpg', 'jpeg', 'png', 'webp'],
    this.supportEmail = 'support@edukkit.com',
    this.supportPhone = '+91 98765 43210',
    this.supportWhatsapp = '+91 98765 43210',
    this.supportWorkingHours = 'Mon–Sat, 9:00 AM – 6:00 PM IST',
    this.policyHeadline = 'All Edukkit Store products are checked and packed before dispatch.',
    this.hasReplacementWarranty = false,
  });

  String get reportingDeadlineText {
    if (damageClaimReportingWindowDays != null &&
        damageClaimReportingWindowDays! > 0) {
      return 'Report damaged items within $damageClaimReportingWindowDays day${damageClaimReportingWindowDays! > 1 ? 's' : ''} of delivery.';
    }
    return 'Report damaged items as soon as possible after delivery.';
  }

  StorePolicyConfig copyWith({
    int? damageClaimReportingWindowDays,
    bool clearReportingWindow = false,
    int? maxVideoUploadSizeMb,
    List<String>? acceptedVideoFormats,
    List<String>? acceptedImageFormats,
    String? supportEmail,
    String? supportPhone,
    String? supportWhatsapp,
    String? supportWorkingHours,
    String? policyHeadline,
    bool? hasReplacementWarranty,
  }) {
    return StorePolicyConfig(
      damageClaimReportingWindowDays: clearReportingWindow
          ? null
          : (damageClaimReportingWindowDays ??
              this.damageClaimReportingWindowDays),
      maxVideoUploadSizeMb:
          maxVideoUploadSizeMb ?? this.maxVideoUploadSizeMb,
      acceptedVideoFormats:
          acceptedVideoFormats ?? this.acceptedVideoFormats,
      acceptedImageFormats:
          acceptedImageFormats ?? this.acceptedImageFormats,
      supportEmail: supportEmail ?? this.supportEmail,
      supportPhone: supportPhone ?? this.supportPhone,
      supportWhatsapp: supportWhatsapp ?? this.supportWhatsapp,
      supportWorkingHours:
          supportWorkingHours ?? this.supportWorkingHours,
      policyHeadline: policyHeadline ?? this.policyHeadline,
      hasReplacementWarranty:
          hasReplacementWarranty ?? this.hasReplacementWarranty,
    );
  }
}

