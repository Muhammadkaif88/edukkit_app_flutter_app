import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/core.dart';
import 'models/store_models.dart';
import 'controllers/store_controller.dart';
import 'store_diy_kit_detail_screen.dart';

enum DiyKitSortOption { popular, newest, priceLowToHigh, priceHighToLow, rating }

/// Store-specific DIY Kits Shopping Screen (Accessed via Store Home -> Popular DIY Kits -> View All)
class StoreDiyKitsScreen extends StatefulWidget {
  final String? initialFilter;

  const StoreDiyKitsScreen({
    super.key,
    this.initialFilter,
  });

  @override
  State<StoreDiyKitsScreen> createState() => _StoreDiyKitsScreenState();
}

class _StoreDiyKitsScreenState extends State<StoreDiyKitsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategoryFilter = 'All';
  String _selectedDifficultyFilter = 'All';
  String _selectedPriceRange = 'All';
  bool _inStockOnly = false;
  DiyKitSortOption _currentSort = DiyKitSortOption.popular;

  final List<String> _quickFilters = [
    'All',
    'Robotics',
    'Electronics',
    'IoT',
    'Beginner',
    'Intermediate',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialFilter != null) {
      _selectedCategoryFilter = widget.initialFilter!;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<StoreProduct> _getFilteredDiyKits(List<StoreProduct> allProducts) {
    // 1. Filter ONLY DIY Kits
    List<StoreProduct> kits = allProducts
        .where((p) => p.categoryId == 'diy_kits' || p.isDIYKit)
        .toList();

    // 2. Search query filter
    if (_searchQuery.trim().isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      kits = kits.where((k) {
        final nameMatch = k.name.toLowerCase().contains(query);
        final descMatch = k.description.toLowerCase().contains(query);
        final subCatMatch =
            k.subCategory?.toLowerCase().contains(query) ?? false;
        final buildMatch =
            k.whatYouBuild?.toLowerCase().contains(query) ?? false;
        return nameMatch || descMatch || subCatMatch || buildMatch;
      }).toList();
    }

    // 3. Category filter
    if (_selectedCategoryFilter != 'All') {
      if (_selectedCategoryFilter == 'Beginner' ||
          _selectedCategoryFilter == 'Intermediate' ||
          _selectedCategoryFilter == 'Advanced') {
        kits = kits
            .where((k) =>
                k.difficulty?.toLowerCase() ==
                _selectedCategoryFilter.toLowerCase())
            .toList();
      } else {
        kits = kits.where((k) {
          final sub = k.subCategory?.toLowerCase() ?? '';
          final name = k.name.toLowerCase();
          final desc = k.description.toLowerCase();
          final target = _selectedCategoryFilter.toLowerCase();
          return sub.contains(target) ||
              name.contains(target) ||
              desc.contains(target);
        }).toList();
      }
    }

    // 4. Difficulty filter (from modal)
    if (_selectedDifficultyFilter != 'All') {
      kits = kits
          .where((k) =>
              k.difficulty?.toLowerCase() ==
              _selectedDifficultyFilter.toLowerCase())
          .toList();
    }

    // 5. Price range filter
    if (_selectedPriceRange == 'Under ₹500') {
      kits = kits.where((k) => k.price < 500).toList();
    } else if (_selectedPriceRange == '₹500 - ₹1000') {
      kits = kits.where((k) => k.price >= 500 && k.price <= 1000).toList();
    } else if (_selectedPriceRange == '₹1000 - ₹1500') {
      kits = kits.where((k) => k.price > 1000 && k.price <= 1500).toList();
    } else if (_selectedPriceRange == 'Above ₹1500') {
      kits = kits.where((k) => k.price > 1500).toList();
    }

    // 6. In-stock filter
    if (_inStockOnly) {
      kits = kits.where((k) => k.isAvailable).toList();
    }

    // 7. Sort
    switch (_currentSort) {
      case DiyKitSortOption.popular:
        kits.sort((a, b) => b.reviewCount.compareTo(a.reviewCount));
        break;
      case DiyKitSortOption.newest:
        kits.sort((a, b) => (b.isNewArrival ? 1 : 0)
            .compareTo(a.isNewArrival ? 1 : 0));
        break;
      case DiyKitSortOption.priceLowToHigh:
        kits.sort((a, b) => a.price.compareTo(b.price));
        break;
      case DiyKitSortOption.priceHighToLow:
        kits.sort((a, b) => b.price.compareTo(a.price));
        break;
      case DiyKitSortOption.rating:
        kits.sort((a, b) => b.rating.compareTo(a.rating));
        break;
    }

    return kits;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return ListenableBuilder(
      listenable: StoreController.instance,
      builder: (context, _) {
        final products = StoreController.instance.products;
        final diyKits = _getFilteredDiyKits(products);

        return Scaffold(
          backgroundColor: context.scaffoldBg,
          body: SafeArea(
            bottom: false,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // ── 1. Top App Bar ──────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: _buildTopHeader(context),
                  ),
                ),

                // ── 2. Search & Filter Bar ──────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: _buildSearchBar(context),
                  ),
                ),

                // ── 3. Horizontal Filter Chips ──────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: _buildQuickFilterChips(),
                  ),
                ),

                // ── 4. Section Title & Results Count ────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Explore DIY Kits',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: context.textPrimary,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Build real projects and learn by doing.',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: context.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF2E1065).withValues(alpha: 0.5) : const Color(0xFFEEF2FF),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${diyKits.length} Kits',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF5B50EC),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── 5. Product Grid or Empty State ──────────────────────────
                if (diyKits.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _buildEmptyState(),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.56,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 14,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          return _buildDiyKitCard(context, diyKits[index]);
                        },
                        childCount: diyKits.length,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Top Header with Back Arrow, Title, Subtitle and Cart Icon with Badge
  Widget _buildTopHeader(BuildContext context) {
    final cartCount = StoreController.instance.cartCount;

    return Row(
      children: [
        // Back Button returning to Store Home
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => Navigator.maybePop(context),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: context.cardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.borderColor),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 18,
                color: context.buttonIconColor,
              ),
            ),
          ),
        ),

        const SizedBox(width: 14),

        // Title
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'DIY Kits',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: context.textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text('🚀', style: TextStyle(fontSize: 18)),
                ],
              ),
              Text(
                'Build • Learn • Create',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: context.textSecondary,
                ),
              ),
            ],
          ),
        ),

        // Cart with Badge
        Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              icon: Icon(
                Icons.shopping_cart_outlined,
                color: context.buttonIconColor,
                size: 24,
              ),
              onPressed: () {
                // Return to Store Home and open Cart tab
                Navigator.maybePop(context);
              },
            ),
            if (cartCount > 0)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Color(0xFF5B50EC),
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  child: Center(
                    child: Text(
                      cartCount > 99 ? '99+' : '$cartCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// Search and Sort/Filter Action Bar
  Widget _buildSearchBar(BuildContext context) {
    final isDark = context.isDarkMode;

    return Row(
      children: [
        // Search Input Field
        Expanded(
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              color: context.cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.borderColor),
              boxShadow: [
                BoxShadow(
                  color: isDark ? const Color(0x28000000) : const Color(0x04000000),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (val) {
                setState(() => _searchQuery = val);
              },
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: context.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Search DIY kits...',
                hintStyle: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: context.textSecondary,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: context.textSecondary,
                  size: 20,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear_rounded, size: 18, color: context.textSecondary),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ),

        const SizedBox(width: 10),

        // Sort & Filter Button
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _showSortFilterBottomSheet(context),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 46,
              width: 46,
              decoration: BoxDecoration(
                color: (_selectedDifficultyFilter != 'All' ||
                        _selectedPriceRange != 'All' ||
                        _inStockOnly ||
                        _currentSort != DiyKitSortOption.popular)
                    ? const Color(0xFF5D3AC8)
                    : context.cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: (_selectedDifficultyFilter != 'All' ||
                          _selectedPriceRange != 'All' ||
                          _inStockOnly ||
                          _currentSort != DiyKitSortOption.popular)
                      ? const Color(0xFF5D3AC8)
                      : context.borderColor,
                ),
              ),
              child: Icon(
                Icons.tune_rounded,
                color: (_selectedDifficultyFilter != 'All' ||
                        _selectedPriceRange != 'All' ||
                        _inStockOnly ||
                        _currentSort != DiyKitSortOption.popular)
                    ? Colors.white
                    : context.buttonIconColor,
                size: 20,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Compact Horizontal Quick Filter Chips (All, Robotics, Electronics, IoT, Beginner, Intermediate)
  Widget _buildQuickFilterChips() {
    final isDark = context.isDarkMode;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: _quickFilters.map((filter) {
          final isSelected = _selectedCategoryFilter == filter;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  setState(() {
                    _selectedCategoryFilter = filter;
                  });
                },
                borderRadius: BorderRadius.circular(20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF5D3AC8)
                        : (isDark ? context.cardBg : Colors.white),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF5D3AC8)
                          : context.borderColor,
                      width: 1.0,
                    ),
                    boxShadow: [
                      if (isSelected)
                        BoxShadow(
                          color: const Color(0xFF5D3AC8).withValues(alpha: 0.25),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                    ],
                  ),
                  child: Text(
                    filter,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : context.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Store DIY Kit Product Card
  Widget _buildDiyKitCard(BuildContext context, StoreProduct kit) {
    final isDark = context.isDarkMode;
    final isWishlisted = StoreController.instance.isWishlisted(kit.id);

    return Container(
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x28000000) : const Color(0x06000000),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => StoreDiyKitDetailScreen(kit: kit),
              ),
            );
          },
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Image Container with Badges ──
                Stack(
                  children: [
                    Container(
                      height: 116,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: isDark ? context.surfaceSubtleBg : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.asset(
                        kit.images.first,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: isDark ? context.surfaceSubtleBg : const Color(0xFFEEF2FF),
                          child: const Center(
                            child: Icon(
                              Icons.extension_rounded,
                              size: 36,
                              color: Color(0xFF5D3AC8),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Top Left Badge
                    if (kit.badge != null || kit.isBestSeller)
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: kit.isBestSeller
                                ? const Color(0xFFE11D48)
                                : const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            kit.badge ?? 'DIY KIT',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ),

                    // Top Right Wishlist Button
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            StoreController.instance.toggleWishlist(kit.id);
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: isDark ? context.surfaceSubtleBg : Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x14000000),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                            child: Icon(
                              isWishlisted
                                   ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 15,
                              color: isWishlisted
                                  ? const Color(0xFFE11D48)
                                  : context.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // ── Kit Name ──
                Text(
                  kit.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: context.textPrimary,
                    height: 1.2,
                  ),
                ),

                const SizedBox(height: 4),

                // ── Rating & Duration ──
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: Color(0xFFF59E0B),
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '${kit.rating}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: context.textPrimary,
                      ),
                    ),
                    Text(
                      ' (${kit.reviewCount})',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: context.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: isDark ? context.surfaceSubtleBg : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        kit.kitDifficulty,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: isDark ? context.textPrimary : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),

                const Spacer(),

                // ── Price Row ──
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '₹${kit.price.toInt()}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: context.textPrimary,
                      ),
                    ),
                    if (kit.hasDiscount) ...[
                      const SizedBox(width: 4),
                      Text(
                        '₹${kit.compareAtPrice!.toInt()}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: context.textSecondary,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 6),

                // ── Add to Cart Button ──
                SizedBox(
                  width: double.infinity,
                  height: 32,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      StoreController.instance.addToCart(kit);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Row(
                            children: [
                              const Icon(Icons.check_circle_rounded,
                                  color: Colors.white, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Added "${kit.name}" to Cart ✓',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: const Color(0xFF5B50EC),
                          duration: const Duration(seconds: 2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5B50EC),
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                    icon: const Icon(Icons.shopping_bag_outlined,
                        size: 13, color: Colors.white),
                    label: Text(
                      'Add to Cart',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Empty State Widget when search/filter returns 0 items
  Widget _buildEmptyState() {
    final isDark = context.isDarkMode;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF2E1065).withValues(alpha: 0.5) : const Color(0xFFEEF2FF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.extension_off_rounded,
                size: 52,
                color: Color(0xFF5B50EC),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No DIY Kits Found',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Try changing your search query or filter criteria.',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: context.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _searchController.clear();
                  _searchQuery = '';
                  _selectedCategoryFilter = 'All';
                  _selectedDifficultyFilter = 'All';
                  _selectedPriceRange = 'All';
                  _inStockOnly = false;
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5B50EC),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
              ),
              child: Text(
                'View All Kits',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Sort and Filter Bottom Sheet
  void _showSortFilterBottomSheet(BuildContext context) {
    final isDark = context.isDarkMode;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              decoration: BoxDecoration(
                color: context.surfaceBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark ? context.borderColor : const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Sort & Filter DIY Kits',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: context.textPrimary,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            _currentSort = DiyKitSortOption.popular;
                            _selectedCategoryFilter = 'All';
                            _selectedDifficultyFilter = 'All';
                            _selectedPriceRange = 'All';
                            _inStockOnly = false;
                          });
                          setState(() {});
                        },
                        child: const Text('Reset'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Sort Options
                  Text(
                    'SORT BY',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: context.textSecondary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildFilterChoiceChip(
                        'Most Popular',
                        _currentSort == DiyKitSortOption.popular,
                        () => setModalState(
                            () => _currentSort = DiyKitSortOption.popular),
                      ),
                      _buildFilterChoiceChip(
                        'Newest First',
                        _currentSort == DiyKitSortOption.newest,
                        () => setModalState(
                            () => _currentSort = DiyKitSortOption.newest),
                      ),
                      _buildFilterChoiceChip(
                        'Price: Low to High',
                        _currentSort == DiyKitSortOption.priceLowToHigh,
                        () => setModalState(
                            () => _currentSort = DiyKitSortOption.priceLowToHigh),
                      ),
                      _buildFilterChoiceChip(
                        'Price: High to Low',
                        _currentSort == DiyKitSortOption.priceHighToLow,
                        () => setModalState(
                            () => _currentSort = DiyKitSortOption.priceHighToLow),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Difficulty
                  Text(
                    'DIFFICULTY LEVEL',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: context.textSecondary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['All', 'Beginner', 'Intermediate', 'Advanced']
                        .map((diff) {
                      return _buildFilterChoiceChip(
                        diff,
                        _selectedDifficultyFilter == diff,
                        () => setModalState(
                            () => _selectedDifficultyFilter = diff),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 16),

                  // Price Range
                  Text(
                    'PRICE RANGE',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: context.textSecondary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      'All',
                      'Under ₹500',
                      '₹500 - ₹1000',
                      '₹1000 - ₹1500',
                      'Above ₹1500',
                    ].map((p) {
                      return _buildFilterChoiceChip(
                        p,
                        _selectedPriceRange == p,
                        () => setModalState(() => _selectedPriceRange = p),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 16),

                  // In Stock Switch
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'In Stock Only',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: context.textPrimary,
                        ),
                      ),
                      Switch(
                        value: _inStockOnly,
                        activeTrackColor: const Color(0xFF5B50EC),
                        activeThumbColor: Colors.white,
                        onChanged: (val) {
                          setModalState(() => _inStockOnly = val);
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Apply Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {});
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF5B50EC),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Apply Filters',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFilterChoiceChip(
      String label, bool isSelected, VoidCallback onTap) {
    final isDark = context.isDarkMode;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF5D3AC8) : (isDark ? context.surfaceSubtleBg : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? Colors.white : context.textPrimary,
          ),
        ),
      ),
    );
  }
}

