import 'package:flutter/material.dart';
import '../screens/store/models/store_models.dart';
import '../services/api_service.dart';

/// Provides the list of store products fetched from the FastAPI backend.
///
/// Replaces the previously hardcoded store_data.dart and diy_kits_data.dart lists.
/// Uses StoreProduct.fromBackendJson() for mapping.
class ProductProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<StoreProduct> _allProducts = [];
  List<StoreProduct> _diyKits = [];
  List<StoreProduct> _electronics = [];
  bool _isLoading = false;
  String? _error;

  List<StoreProduct> get allProducts => _allProducts;
  List<StoreProduct> get diyKits => _diyKits;
  List<StoreProduct> get electronics => _electronics;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Fetches all active products from FastAPI backend.
  /// Splits into diyKits and electronics automatically by product.type.
  Future<void> fetchProducts() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final results = await _apiService.getProducts();
      _allProducts = results;
      _diyKits = results.where((p) => p.isDIYKit).toList();
      _electronics = results.where((p) => !p.isDIYKit).toList();
    } catch (e) {
      _error = 'Could not load products. Please check your connection.';
      debugPrint('[ProductProvider] fetchProducts error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Fetches only DIY Kits.
  Future<void> fetchDiyKits() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final results = await _apiService.getProducts(productType: 'diy_kit');
      _diyKits = results;
      // Merge back into allProducts
      final nonKit = _allProducts.where((p) => !p.isDIYKit).toList();
      _allProducts = [...results, ...nonKit];
    } catch (e) {
      _error = 'Could not load DIY Kits.';
      debugPrint('[ProductProvider] fetchDiyKits error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
