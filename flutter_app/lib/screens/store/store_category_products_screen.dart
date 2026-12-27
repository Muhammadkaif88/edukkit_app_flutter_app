import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/core.dart';
import 'models/store_models.dart';
import 'controllers/store_controller.dart';
import 'widgets/store_product_card.dart';

enum SortOption { popular, newest, priceLowToHigh, priceHighToLow }

/// Category Product Listing Screen with 2-column grid, sort & filter
class StoreCategoryProductsScreen extends StatefulWidget {
  final StoreCategory? category;
  final String? title;
  final List<StoreProduct>? initialProducts;

  const StoreCategoryProductsScreen({
    super.key,
    this.category,
    this.title,
    this.initialProducts,
  });

  @override
  State<StoreCategoryProductsScreen> createState() =>
      _StoreCategoryProductsScreenState();
}

class _StoreCategoryProductsScreenState
    extends State<StoreCategoryProductsScreen> {
  SortOption _currentSort = SortOption.popular;
  String _selectedPriceRange = 'All';
  bool _inStockOnly = false;
  double _minRating = 0.0;
  String _searchQuery = '';
  bool _isSearching = false;
  final TextEditingController _searchCtrl = TextEditingController();

  List<StoreProduct> get _allProducts {
    if (widget.initialProducts != null) {
      return widget.initialProducts!;
    }
    if (widget.category != null) {
      return StoreController.instance.getProductsForCategory(widget.category!);
    }
    return StoreController.instance.products;
  }

  List<StoreProduct> get _filteredAndSortedProducts {
    List<StoreProduct> list = List.from(_allProducts);

    // Search filter
    if (_searchQuery.isNotEmpty) {
      list = list
          .where((p) =>
              p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              p.description.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }

    // Price range filter
    if (_selectedPriceRange == 'Under ₹200') {
      list = list.where((p) => p.price < 200).toList();
    } else if (_selectedPriceRange == '₹200 - ₹500') {
      list = list.where((p) => p.price >= 200 && p.price <= 500).toList();
    } else if (_selectedPriceRange == '₹500 - ₹1000') {
      list = list.where((p) => p.price > 500 && p.price <= 1000).toList();
    } else if (_selectedPriceRange == 'Above ₹1000') {
      list = list.where((p) => p.price > 1000).toList();
    }

    // In-stock filter
    if (_inStockOnly) {
      list = list.where((p) => p.isAvailable).toList();
    }

    // Rating filter
    if (_minRating > 0.0) {
      list = list.where((p) => p.rating >= _minRating).toList();
    }

    // Sort
    switch (_currentSort) {
      case SortOption.popular:
        list.sort((a, b) => b.reviewCount.compareTo(a.reviewCount));
        break;
      case SortOption.newest:
        list.sort((a, b) => (b.isNewArrival ? 1 : 0).compareTo(a.isNewArrival ? 1 : 0));
        break;
      case SortOption.priceLowToHigh:
        list.sort((a, b) => a.price.compareTo(b.price));
        break;
      case SortOption.priceHighToLow:
        list.sort((a, b) => b.price.compareTo(a.price));
        break;
    }

    return list;
  }

  void _showSortSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.surfaceBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sort Products By',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                _buildSortRadio(SortOption.popular, 'Popularity & Reviews'),
                _buildSortRadio(SortOption.newest, 'Newest Arrivals'),
                _buildSortRadio(SortOption.priceLowToHigh, 'Price: Low to High'),
                _buildSortRadio(SortOption.priceHighToLow, 'Price: High to Low'),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSortRadio(SortOption option, String title) {
    final isSelected = _currentSort == option;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        title,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? const Color(0xFF5B50EC) : context.textPrimary,
        ),
      ),
      trailing: isSelected
          ? const Icon(Icons.check_circle_rounded, color: Color(0xFF5B50EC), size: 20)
          : null,
      onTap: () {
        setState(() {
          _currentSort = option;
        });
        Navigator.pop(context);
      },
    );
  }

  void _showFilterSheet() {
    final isDark = context.isDarkMode;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.surfaceBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Filter Products',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: context.textPrimary,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setModalState(() {
                              _selectedPriceRange = 'All';
                              _inStockOnly = false;
                              _minRating = 0.0;
                            });
                            setState(() {
                              _selectedPriceRange = 'All';
                              _inStockOnly = false;
                              _minRating = 0.0;
                            });
                          },
                          child: Text(
                            'Reset All',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF5B50EC),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Divider(color: context.borderColor),
                    const SizedBox(height: 10),

                    // Price Range
                    Text(
                      'Price Range',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        'All',
                        'Under ₹200',
                        '₹200 - ₹500',
                        '₹500 - ₹1000',
                        'Above ₹1000',
                      ].map((range) {
                        final isSel = _selectedPriceRange == range;
                        return ChoiceChip(
                          label: Text(range),
                          selected: isSel,
                          onSelected: (val) {
                            if (val) {
                              setModalState(() => _selectedPriceRange = range);
                              setState(() => _selectedPriceRange = range);
                            }
                          },
                          selectedColor: const Color(0xFF5B50EC),
                          backgroundColor: isDark ? context.surfaceSubtleBg : const Color(0xFFF1F5F9),
                          labelStyle: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                            color: isSel ? Colors.white : context.textPrimary,
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 16),

                    // In Stock Only
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'In Stock Only',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: context.textPrimary,
                        ),
                      ),
                      value: _inStockOnly,
                      activeTrackColor: const Color(0xFF5B50EC),
                      activeThumbColor: Colors.white,
                      onChanged: (val) {
                        setModalState(() => _inStockOnly = val);
                        setState(() => _inStockOnly = val);
                      },
                    ),

                    const SizedBox(height: 16),

                    // Apply Button
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5B50EC),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'Apply Filters',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final title = widget.title ?? widget.category?.name ?? 'Products';
    final products = _filteredAndSortedProducts;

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
        title: _isSearching
            ? TextField(
                controller: _searchCtrl,
                autofocus: true,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'Search $title...',
                  hintStyle: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: context.textSecondary,
                  ),
                  border: InputBorder.none,
                ),
                onChanged: (val) => setState(() => _searchQuery = val),
              )
            : Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                ),
              ),
        actions: [
          IconButton(
            icon: Icon(
              _isSearching ? Icons.close_rounded : Icons.search_rounded,
              color: context.buttonIconColor,
            ),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _searchCtrl.clear();
                  _searchQuery = '';
                  _isSearching = false;
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // ── Filter and Sort Bar ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: context.cardBg,
            child: Row(
              children: [
                Text(
                  '${products.length} Products',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: context.textSecondary,
                  ),
                ),
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: _showSortSheet,
                  icon: Icon(Icons.sort_rounded, size: 16, color: context.textPrimary),
                  label: Text(
                    'Sort',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: context.textPrimary,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: context.borderColor),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    minimumSize: Size.zero,
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _showFilterSheet,
                  icon: const Icon(Icons.filter_list_rounded, size: 16, color: Color(0xFF5B50EC)),
                  label: Text(
                    'Filter',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF5B50EC),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: isDark ? const Color(0xFF4C1D95) : const Color(0xFFDDD6FE)),
                    backgroundColor: isDark ? const Color(0xFF2E1065).withValues(alpha: 0.5) : const Color(0xFFF3F0FF),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    minimumSize: Size.zero,
                  ),
                ),
              ],
            ),
          ),

          // ── 2-Column Product Grid ──
          Expanded(
            child: products.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 56,
                          color: context.textSecondary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No products found',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: context.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Try clearing your filters or search keywords.',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            color: context.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    physics: const BouncingScrollPhysics(),
                    itemCount: products.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.58,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemBuilder: (context, index) {
                      return StoreProductCard(
                        product: products[index],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

