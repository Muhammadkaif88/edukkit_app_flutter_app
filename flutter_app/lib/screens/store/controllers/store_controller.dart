import 'package:flutter/material.dart';
import '../models/store_models.dart';
import '../data/store_data.dart';
import '../services/delivery_fee_service.dart';
import '../../../services/api_service.dart';
import '../../../services/auth_token_store.dart';

/// Central Reactive Controller for Edukkit Store
class StoreController extends ChangeNotifier {
  // Singleton pattern for easy global access within Store
  static final StoreController instance = StoreController._internal();

  StoreController._internal() {
    _initDemoState();
  }

  factory StoreController() => instance;

  final List<StoreCartItem> _cartItems = [];
  final Set<String> _wishlistIds = {};
  final List<StoreOrder> _orders = [];
  final List<StoreCategory> _categories = [];
  final List<StoreProduct> _products = [];
  final List<StoreAddress> _addresses = [];
  final List<StoreDamageClaim> _damageClaims = [];
  StorePolicyConfig _policyConfig = const StorePolicyConfig();

  void _initDemoState() {
    _categories.clear();
    _categories.addAll(kStoreCategories);
    _products.clear();
    _cartItems.clear();
    _orders.clear();
    _addresses.clear();

    // Load real products & orders from backend only once authenticated
    if (AuthTokenStore.hasActiveSessionSync) {
      loadProducts();
      loadMyOrders();
    }
  }

  /// Clears user-specific cached store state on logout.
  void clearUserSession() {
    _orders.clear();
    _cartItems.clear();
    _products.clear();
    notifyListeners();
  }

  /// Load products from backend API
  Future<void> loadProducts() async {
    try {
      final apiProducts = await ApiService().getProducts();
      if (apiProducts.isNotEmpty) {
        _products.clear();
        _products.addAll(apiProducts);
        _refreshAllCategoryProductCounts();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Failed to load real products: $e');
    }
  }

  bool _isLoadingOrders = false;
  bool get isLoadingOrders => _isLoadingOrders;

  /// Load real orders for authenticated user from backend API
  Future<void> loadMyOrders() async {
    _isLoadingOrders = true;
    notifyListeners();
    try {
      final backendOrders = await ApiService().getMyOrders();
      if (backendOrders.isNotEmpty) {
        final parsed = backendOrders
            .map((json) => StoreOrder.fromBackendJson(json))
            .toList();

        // Merge with local orders (real backend orders take priority)
        final Map<String, StoreOrder> mergedMap = {};
        for (final o in parsed) {
          mergedMap[o.id] = o;
        }
        for (final local in _orders) {
          if (!mergedMap.containsKey(local.id)) {
            mergedMap[local.id] = local;
          }
        }

        _orders.clear();
        _orders.addAll(mergedMap.values);
        _orders.sort((a, b) => b.date.compareTo(a.date));
      }
    } catch (e) {
      debugPrint('[StoreController] loadMyOrders error: $e');
    } finally {
      _isLoadingOrders = false;
      notifyListeners();
    }
  }

  /// Exact, robust matching between a product and a category
  static bool isProductInCategory(StoreProduct product, StoreCategory category) {
    final catId = category.id.toLowerCase().trim();
    final catName = category.name.toLowerCase().trim();
    final pCatId = product.categoryId.toLowerCase().trim();
    final pCatName = product.categoryName.toLowerCase().trim();

    if (pCatId == catId || pCatName == catName) return true;

    // DIY Kits
    if ((catId == 'diy_kits' || catName == 'diy kits') &&
        (product.isDIYKit || pCatId == 'diy_kits' || pCatName == 'diy kits')) {
      return true;
    }

    // Dev Boards
    if ((catId == 'boards' || catName.contains('dev board')) &&
        (pCatId == 'boards' || pCatName.contains('dev board'))) {
      return true;
    }

    // IoT & Smart
    if ((catId == 'iot_smart' || catName.contains('iot')) &&
        (pCatId == 'iot_smart' || pCatName.contains('iot'))) {
      return true;
    }

    // Motors & Drivers
    if ((catId == 'motors_drivers' || catName.contains('motor')) &&
        (pCatId == 'motors_drivers' || pCatName.contains('motor'))) {
      return true;
    }

    // Tools & Accessories
    if ((catId == 'tools_accessories' || catName.contains('tool')) &&
        (pCatId == 'tools_accessories' || pCatName.contains('tool'))) {
      return true;
    }

    // 3D Printing
    if ((catId == '3d_printing' || catName.contains('3d')) &&
        (pCatId == '3d_printing' || pCatName.contains('3d'))) {
      return true;
    }

    // School Projects
    if ((catId == 'school_projects' || catName.contains('school')) &&
        (pCatId == 'school_projects' || pCatName.contains('school'))) {
      return true;
    }

    // Robotics
    if ((catId == 'robotics' || catName == 'robotics') &&
        (pCatId == 'robotics' || pCatName == 'robotics')) {
      return true;
    }

    // Electronics
    if ((catId == 'electronics' || catName == 'electronics') &&
        (pCatId == 'electronics' || pCatName == 'electronics')) {
      return true;
    }

    // Sensors
    if ((catId == 'sensors' || catName == 'sensors') &&
        (pCatId == 'sensors' || pCatName == 'sensors')) {
      return true;
    }

    // Modules
    if ((catId == 'modules' || catName == 'modules') &&
        (pCatId == 'modules' || pCatName == 'modules')) {
      return true;
    }

    // Components
    if ((catId == 'components' || catName == 'components') &&
        (pCatId == 'components' || pCatName == 'components')) {
      return true;
    }

    // Courses
    if ((catId == 'courses' || catName == 'courses') &&
        (pCatId == 'courses' || pCatName == 'courses')) {
      return true;
    }

    return false;
  }

  int getProductCountForCategory(StoreCategory category) {
    return _products.where((p) => isProductInCategory(p, category)).length;
  }

  List<StoreProduct> getProductsForCategory(StoreCategory category) {
    return _products.where((p) => isProductInCategory(p, category)).toList();
  }

  void _refreshAllCategoryProductCounts() {
    for (int i = 0; i < _categories.length; i++) {
      final count = getProductCountForCategory(_categories[i]);
      _categories[i] = _categories[i].copyWith(productCount: count);
    }
  }

  // ── Getters ─────────────────────────────────────────────────────────
  List<StoreCartItem> get cartItems => List.unmodifiable(_cartItems);
  Set<String> get wishlistIds => Set.unmodifiable(_wishlistIds);
  List<StoreOrder> get orders => List.unmodifiable(_orders);
  List<StoreCategory> get categories => List.unmodifiable(_categories);
  List<StoreCategory> get activeCategories =>
      _categories.where((c) => c.isActive).toList();
  List<StoreProduct> get products => List.unmodifiable(_products);
  List<StoreDamageClaim> get damageClaims => List.unmodifiable(_damageClaims);
  StorePolicyConfig get policyConfig => _policyConfig;


  int get cartCount => _cartItems.fold(0, (sum, item) => sum + item.quantity);

  double get cartSubtotal =>
      _cartItems.fold(0.0, (sum, item) => sum + item.totalPrice);

  DeliveryFeeResult get deliveryFeeResult =>
      DeliveryFeeService.calculate(defaultAddress);

  double get deliveryFee =>
      _cartItems.isEmpty ? 0.0 : deliveryFeeResult.amount;

  double get discountAmount => cartSubtotal > 1500.0 ? 100.0 : 0.0;

  double get cartTotal =>
      _cartItems.isEmpty ? 0.0 : (cartSubtotal + deliveryFee - discountAmount);

  // ── Category Management (Admin CRUD) ─────────────────────────────────

  /// Add a new category
  void addCategory(StoreCategory category) {
    _categories.add(category);
    notifyListeners();
  }

  /// Update an existing category
  void updateCategory(StoreCategory updatedCategory) {
    final idx = _categories.indexWhere((c) => c.id == updatedCategory.id);
    if (idx >= 0) {
      _categories[idx] = updatedCategory;
      notifyListeners();
    }
  }

  /// Delete / Cancel a category
  void deleteCategory(String categoryId) {
    _categories.removeWhere((c) => c.id == categoryId);
    notifyListeners();
  }

  /// Toggle category active / inactive state
  void toggleCategoryStatus(String categoryId) {
    final idx = _categories.indexWhere((c) => c.id == categoryId);
    if (idx >= 0) {
      _categories[idx] =
          _categories[idx].copyWith(isActive: !_categories[idx].isActive);
      notifyListeners();
    }
  }

  /// Reorder categories
  void reorderCategories(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex--;
    final item = _categories.removeAt(oldIndex);
    _categories.insert(newIndex, item);
    notifyListeners();
  }

  /// Reset categories to default 13 first-class categories
  void resetCategoriesToDefault() {
    _categories.clear();
    _categories.addAll(kStoreCategories);
    notifyListeners();
  }

  // ── Product Management (Admin CRUD) ──────────────────────────────────
  void addProduct(StoreProduct product) {
    _products.add(product);
    // Update category count
    _updateCategoryProductCount(product.categoryId);
    notifyListeners();
  }

  void updateProduct(StoreProduct product) {
    final idx = _products.indexWhere((p) => p.id == product.id);
    if (idx >= 0) {
      final oldCatId = _products[idx].categoryId;
      _products[idx] = product;
      if (oldCatId != product.categoryId) {
        _updateCategoryProductCount(oldCatId);
        _updateCategoryProductCount(product.categoryId);
      }
      notifyListeners();
    }
  }

  void deleteProduct(String productId) {
    final idx = _products.indexWhere((p) => p.id == productId);
    if (idx >= 0) {
      final catId = _products[idx].categoryId;
      _products.removeAt(idx);
      _updateCategoryProductCount(catId);
      notifyListeners();
    }
  }

  void _updateCategoryProductCount(String categoryId) {
    final count = _products.where((p) => p.categoryId == categoryId).length;
    final catIdx = _categories.indexWhere((c) => c.id == categoryId);
    if (catIdx >= 0) {
      _categories[catIdx] = _categories[catIdx].copyWith(productCount: count);
    }
  }

  // ── Cart Operations ─────────────────────────────────────────────────
  void addToCart(StoreProduct product, {int quantity = 1}) {
    final idx = _cartItems.indexWhere((item) => item.product.id == product.id);
    if (idx >= 0) {
      _cartItems[idx].quantity += quantity;
    } else {
      _cartItems.add(StoreCartItem(product: product, quantity: quantity));
    }
    notifyListeners();
  }

  void removeFromCart(String productId) {
    _cartItems.removeWhere((item) => item.product.id == productId);
    notifyListeners();
  }

  void updateQuantity(String productId, int delta) {
    final idx = _cartItems.indexWhere((item) => item.product.id == productId);
    if (idx >= 0) {
      final newQty = _cartItems[idx].quantity + delta;
      if (newQty <= 0) {
        _cartItems.removeAt(idx);
      } else {
        _cartItems[idx].quantity = newQty;
      }
      notifyListeners();
    }
  }

  void clearCart() {
    _cartItems.clear();
    notifyListeners();
  }

  // ── Wishlist Operations ─────────────────────────────────────────────
  bool isWishlisted(String productId) => _wishlistIds.contains(productId);

  void toggleWishlist(String productId) {
    if (_wishlistIds.contains(productId)) {
      _wishlistIds.remove(productId);
    } else {
      _wishlistIds.add(productId);
    }
    notifyListeners();
  }

  List<StoreProduct> get wishlistProducts =>
      _products.where((p) => _wishlistIds.contains(p.id)).toList();

  // ── Orders & Cashfree Payment Operations ────────────────────────────

  /// Create a pending order before starting Cashfree checkout
  StoreOrder createPendingOrder({
    required String orderId,
    required String address,
    required StoreAddress storeAddress,
    required double itemsTotal,
    required double deliveryFee,
    required String deliveryRegion,
    required String deliveryFeeRule,
    required double discount,
    required double totalPayable,
    String? cashfreeOrderId,
    String? paymentSessionId,
    List<StoreCartItem>? directBuyItems,
  }) {
    final itemsToBuy = directBuyItems ?? List<StoreCartItem>.from(_cartItems);

    final pendingOrder = StoreOrder(
      id: orderId,
      date: DateTime.now(),
      items: itemsToBuy,
      subtotal: itemsTotal,
      delivery: deliveryFee,
      discount: discount,
      total: totalPayable,
      status: OrderStatus.orderPlaced,
      paymentStatus: PaymentStatus.pending,
      shippingAddress: address,
      paymentMethod: 'Cashfree Online (UPI / Card)',
      trackingNumber:
          'EDK-TRK-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      deliveryRegion: deliveryRegion,
      deliveryFeeRule: deliveryFeeRule,
      cashfreeOrderId: cashfreeOrderId,
      paymentSessionId: paymentSessionId,
      paymentAttemptCount: 1,
    );

    // Check if order already exists in list, otherwise insert
    final existingIdx = _orders.indexWhere((o) => o.id == orderId);
    if (existingIdx != -1) {
      _orders[existingIdx] = pendingOrder;
    } else {
      _orders.insert(0, pendingOrder);
    }
    notifyListeners();
    return pendingOrder;
  }

  /// Finalize an order after authoritative backend payment verification
  void finalizePaidOrder({
    required String orderId,
    required String cashfreePaymentId,
    String? paymentMethod,
    bool isDirectBuy = false,
  }) {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx != -1) {
      _orders[idx] = _orders[idx].copyWith(
        status: OrderStatus.confirmed,
        paymentStatus: PaymentStatus.paid,
        cashfreePaymentId: cashfreePaymentId,
        paymentMethod: paymentMethod ?? 'Cashfree / UPI Online',
      );
    }

    if (!isDirectBuy) {
      _cartItems.clear();
    }
    notifyListeners();
  }

  /// Retrieve an order by its ID
  StoreOrder? getOrderById(String orderId) {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    return idx != -1 ? _orders[idx] : null;
  }

  /// Mark order as failed
  void markOrderFailed(String orderId) {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx != -1) {
      _orders[idx] = _orders[idx].copyWith(
        paymentStatus: PaymentStatus.failed,
      );
      notifyListeners();
    }
  }

  /// Mark order as cancelled
  void markOrderCancelled(String orderId) {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx != -1) {
      _orders[idx] = _orders[idx].copyWith(
        paymentStatus: PaymentStatus.cancelled,
      );
      notifyListeners();
    }
  }

  StoreOrder placeOrder({
    required String address,
    required String paymentMethod,
    StoreAddress? storeAddress,
    double? customDeliveryFee,
  }) {
    final feeResult = DeliveryFeeService.calculate(storeAddress ?? defaultAddress);
    final deliveryAmount = customDeliveryFee ?? feeResult.amount;
    final finalTotal = cartSubtotal + deliveryAmount - discountAmount;

    final newOrder = StoreOrder(
      id: '#EDK-${1025 + _orders.length}',
      date: DateTime.now(),
      items: List.from(_cartItems),
      subtotal: cartSubtotal,
      delivery: deliveryAmount,
      discount: discountAmount,
      total: finalTotal,
      status: OrderStatus.orderPlaced,
      paymentStatus: PaymentStatus.paid,
      shippingAddress: address,
      paymentMethod: paymentMethod,
      trackingNumber:
          'EDK-TRK-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      deliveryRegion: feeResult.region,
      deliveryFeeRule: feeResult.rule,
    );

    _orders.insert(0, newOrder);
    _cartItems.clear();
    notifyListeners();
    return newOrder;
  }

  // ── Address Operations ───────────────────────────────────────────────
  List<StoreAddress> get addresses => List.unmodifiable(_addresses);

  StoreAddress? get defaultAddress {
    try {
      return _addresses.firstWhere((a) => a.isDefault);
    } catch (_) {
      return _addresses.isNotEmpty ? _addresses.first : null;
    }
  }

  void addAddress(StoreAddress address) {
    if (address.isDefault || _addresses.isEmpty) {
      // Unset previous defaults
      for (int i = 0; i < _addresses.length; i++) {
        _addresses[i] = _addresses[i].copyWith(isDefault: false);
      }
      _addresses.add(address.copyWith(isDefault: true));
    } else {
      _addresses.add(address);
    }
    notifyListeners();
  }

  void updateAddress(StoreAddress updated) {
    final idx = _addresses.indexWhere((a) => a.id == updated.id);
    if (idx >= 0) {
      if (updated.isDefault) {
        for (int i = 0; i < _addresses.length; i++) {
          if (i != idx) {
            _addresses[i] = _addresses[i].copyWith(isDefault: false);
          }
        }
      }
      _addresses[idx] = updated;
      notifyListeners();
    }
  }

  void deleteAddress(String addressId) {
    final idx = _addresses.indexWhere((a) => a.id == addressId);
    if (idx >= 0) {
      final wasDefault = _addresses[idx].isDefault;
      _addresses.removeAt(idx);
      if (wasDefault && _addresses.isNotEmpty) {
        _addresses[0] = _addresses[0].copyWith(isDefault: true);
      }
      notifyListeners();
    }
  }

  void setDefaultAddress(String addressId) {
    for (int i = 0; i < _addresses.length; i++) {
      _addresses[i] =
          _addresses[i].copyWith(isDefault: _addresses[i].id == addressId);
    }
    notifyListeners();
  }

  // ── Damaged Item Claims Operations ──────────────────────────────────
  StoreDamageClaim submitDamageClaim({
    required String orderId,
    required String productName,
    required String damageDescription,
    String? videoPath,
    String? videoName,
    int? videoSizeBytes,
    List<String> photoPaths = const [],
    String? additionalNotes,
  }) {
    final newClaim = StoreDamageClaim(
      id: '#CLM-${7800 + _damageClaims.length + 1}',
      orderId: orderId,
      productName: productName,
      damageDescription: damageDescription,
      videoPath: videoPath,
      videoName: videoName,
      videoSizeBytes: videoSizeBytes,
      photoPaths: List.from(photoPaths),
      additionalNotes: additionalNotes,
      status: DamageClaimStatus.underReview,
      submittedAt: DateTime.now(),
    );

    _damageClaims.insert(0, newClaim);
    notifyListeners();
    return newClaim;
  }

  void updateClaimStatus(String claimId, DamageClaimStatus newStatus, {String? adminNotes}) {
    final idx = _damageClaims.indexWhere((c) => c.id == claimId);
    if (idx >= 0) {
      _damageClaims[idx] = _damageClaims[idx].copyWith(
        status: newStatus,
        adminNotes: adminNotes ?? _damageClaims[idx].adminNotes,
      );
      notifyListeners();
    }
  }

  // ── Admin Policy Configuration Operations ────────────────────────────
  void updatePolicyConfig(StorePolicyConfig newConfig) {
    _policyConfig = newConfig;
    notifyListeners();
  }
}


