import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/core.dart';
import '../../../features/home/models/hero_banner_model.dart';
import 'models/store_models.dart';
import 'controllers/store_controller.dart';
import 'widgets/store_search_bar.dart';
import 'widgets/store_hero_banner.dart';
import 'widgets/store_product_card.dart';
import 'widgets/store_benefits_strip.dart';
import 'store_category_products_screen.dart';
import 'store_diy_kits_screen.dart';

/// Store Home Tab Screen matching the "Edukkit — Learn + Build + Buy" specification
/// Balanced physical robotics & electronics marketplace layout:
/// 1. Header -> 2. Search -> 3. Banner -> 4. Compact Categories -> 5. Best Sellers ->
/// 6. New Arrivals -> 7. DIY Kits -> 8. School Projects -> 9. Courses -> 10. Recommended -> 11. Benefits
class StoreHomeTab extends StatelessWidget {
  final VoidCallback? onBackToMainApp;
  final ValueChanged<int>? onSwitchTab;

  const StoreHomeTab({
    super.key,
    this.onBackToMainApp,
    this.onSwitchTab,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoreController.instance,
      builder: (context, _) {
        final products = StoreController.instance.products;
        // Primary physical shopping categories (no courses in the first category row)
        final activeCategories = StoreController.instance.activeCategories
            .where((c) => c.id != 'courses')
            .toList();

        // 1. Filter section datasets (Strictly physical electronics products)
        final bestSellers = products
            .where((p) =>
                p.categoryId != 'courses' &&
                (p.isBestSeller ||
                    p.id == 'prod_b1' ||
                    p.id == 'prod_iot1' ||
                    p.id == 'prod_s1' ||
                    p.id == 'prod_m1' ||
                    p.id == 'prod_m2' ||
                    p.id == 'prod_mod1'))
            .toList();

        final devBoards = products
            .where((p) => p.categoryId == 'boards' || p.categoryId == 'iot_smart')
            .toList();

        final sensorsAndModules = products
            .where((p) => p.categoryId == 'sensors' || p.categoryId == 'modules')
            .toList();

        final roboticsAndMotors = products
            .where((p) =>
                p.categoryId == 'robotics' ||
                p.categoryId == 'motors_drivers' ||
                p.id == 'prod_rob1' ||
                p.id == 'prod_m1' ||
                p.id == 'prod_m2' ||
                p.id == 'prod_m3')
            .toList();

        final diyKitsProducts = products
            .where((p) => p.categoryId == 'diy_kits' || p.isDIYKit)
            .toList();

        final schoolProjectsProducts =
            products.where((p) => p.categoryId == 'school_projects').toList();

        final newArrivals = products
            .where((p) => p.isNewArrival && p.categoryId != 'courses')
            .toList();

        final recommendedProducts = products
            .where((p) =>
                p.categoryId != 'courses' &&
                (p.isFeatured || p.rating >= 4.8) &&
                !p.isBestSeller)
            .toList();

        return Scaffold(
          backgroundColor: context.scaffoldBg,
          body: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── 1. Store Header ─────────────────────────────────────────
                  _buildTopHeader(context),

                  const SizedBox(height: 14),

                  // ── 2. Search Bar ───────────────────────────────────────────
                  const StoreSearchBar(),

                  const SizedBox(height: 16),

                  // ── 3. Promotional Product Banner ───────────────────────────
                  StoreHeroBanner(
                    onBannerTap: (banner) {
                      if (banner.targetValue == 'diy_kits' ||
                          banner.clickAction == BannerClickAction.openCustomScreen) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const StoreDiyKitsScreen(),
                          ),
                        );
                      } else if (banner.targetValue != null &&
                          banner.targetValue!.isNotEmpty) {
                        final matchedCat = activeCategories.firstWhere(
                          (cat) =>
                              cat.id == banner.targetValue ||
                              cat.name.toLowerCase() ==
                                  banner.targetValue!.toLowerCase(),
                          orElse: () => activeCategories.isNotEmpty
                              ? activeCategories.first
                              : const StoreCategory(
                                  id: 'all',
                                  name: 'Products',
                                  icon: Icons.store_rounded,
                                  color: Color(0xFF5D3AC8),
                                  bgColor: Color(0xFFEEF2FF),
                                  productCount: 0,
                                ),
                        );
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StoreCategoryProductsScreen(
                              category: matchedCat,
                            ),
                          ),
                        );
                      } else if (activeCategories.isNotEmpty) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StoreCategoryProductsScreen(
                              category: activeCategories.first,
                            ),
                          ),
                        );
                      }
                    },
                  ),

                  const SizedBox(height: 18),

                  // ── 4. Shop by Category (Compact Single-Row Horizontal Scroller) ──
                  if (activeCategories.isNotEmpty) ...[
                    _buildSectionHeader(
                      context: context,
                      title: 'Shop by Category',
                      subtitle: 'Boards • Sensors • Robotics • Electronics',
                      onViewAll: () =>
                          onSwitchTab?.call(1), // Switch to Categories tab
                    ),
                    const SizedBox(height: 12),
                    _buildCompactCategoryShortcuts(context, activeCategories),
                    const SizedBox(height: 22),
                  ],

                  // ── 5. Best Sellers 🔥 (Physical Electronics Only) ──────────
                  if (bestSellers.isNotEmpty) ...[
                    _buildSectionHeader(
                      context: context,
                      title: 'Best Sellers 🔥',
                      subtitle: 'Most popular boards, sensors & electronics',
                      onViewAll: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StoreCategoryProductsScreen(
                              title: 'Best Sellers',
                              initialProducts: bestSellers,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildHorizontalProductList(bestSellers),
                    const SizedBox(height: 24),
                  ],

                  // ── 6. Development Boards ───────────────────────────────────
                  if (devBoards.isNotEmpty) ...[
                    _buildSectionHeader(
                      context: context,
                      title: 'Development Boards 🧠',
                      subtitle: 'Build your next project with the right board',
                      onViewAll: () {
                        final cat = activeCategories.firstWhere(
                          (c) => c.id == 'boards',
                          orElse: () => activeCategories.first,
                        );
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StoreCategoryProductsScreen(
                              category: cat,
                              initialProducts: devBoards,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildHorizontalProductList(devBoards),
                    const SizedBox(height: 24),
                  ],

                  // ── 7. Sensors & Modules ────────────────────────────────────
                  if (sensorsAndModules.isNotEmpty) ...[
                    _buildSectionHeader(
                      context: context,
                      title: 'Sensors & Modules 📟',
                      subtitle: 'Everything you need to sense, measure and control',
                      onViewAll: () {
                        final cat = activeCategories.firstWhere(
                          (c) => c.id == 'sensors',
                          orElse: () => activeCategories.first,
                        );
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StoreCategoryProductsScreen(
                              category: cat,
                              initialProducts: sensorsAndModules,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildHorizontalProductList(sensorsAndModules),
                    const SizedBox(height: 24),
                  ],

                  // ── 8. Robotics & Motors ────────────────────────────────────
                  if (roboticsAndMotors.isNotEmpty) ...[
                    _buildSectionHeader(
                      context: context,
                      title: 'Robotics & Motors 🤖',
                      subtitle: 'High-torque motors, servos, drivers & robot parts',
                      onViewAll: () {
                        final cat = activeCategories.firstWhere(
                          (c) => c.id == 'robotics',
                          orElse: () => activeCategories.first,
                        );
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StoreCategoryProductsScreen(
                              category: cat,
                              initialProducts: roboticsAndMotors,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildHorizontalProductList(roboticsAndMotors),
                    const SizedBox(height: 24),
                  ],

                  // ── 9. Popular DIY Kits 🚀 ─────────────────────────────────
                  if (diyKitsProducts.isNotEmpty) ...[
                    _buildSectionHeader(
                      context: context,
                      title: 'Popular DIY Kits 🚀',
                      subtitle: 'Complete all-in-one hardware project kits',
                      onViewAll: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const StoreDiyKitsScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildHorizontalProductList(diyKitsProducts),
                    const SizedBox(height: 24),
                  ],

                  // ── 10. School Project Kits 🏫 ──────────────────────────────
                  if (schoolProjectsProducts.isNotEmpty) ...[
                    _buildSectionHeader(
                      context: context,
                      title: 'School Project Kits 🏫',
                      subtitle: 'Science fair, school models & beginner STEM kits',
                      onViewAll: () {
                        final cat = activeCategories.firstWhere(
                          (c) => c.id == 'school_projects',
                          orElse: () => activeCategories.first,
                        );
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StoreCategoryProductsScreen(
                              category: cat,
                              initialProducts: schoolProjectsProducts,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildHorizontalProductList(schoolProjectsProducts),
                    const SizedBox(height: 24),
                  ],

                  // ── 11. New Arrivals ✨ ─────────────────────────────────────
                  if (newArrivals.isNotEmpty) ...[
                    _buildSectionHeader(
                      context: context,
                      title: 'New Arrivals ✨',
                      subtitle: 'Latest tech hardware & components',
                      onViewAll: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StoreCategoryProductsScreen(
                              title: 'New Arrivals',
                              initialProducts: newArrivals,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildHorizontalProductList(newArrivals),
                    const SizedBox(height: 24),
                  ],

                  // ── 12. Recommended for You ⭐ ──────────────────────────────
                  if (recommendedProducts.isNotEmpty) ...[
                    _buildSectionHeader(
                      context: context,
                      title: 'Recommended for You ⭐',
                      subtitle: 'Top-rated maker picks',
                      onViewAll: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StoreCategoryProductsScreen(
                              title: 'Recommended Products',
                              initialProducts: recommendedProducts,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildHorizontalProductList(recommendedProducts),
                    const SizedBox(height: 24),
                  ],

                  // ── 13. Trust & Benefits Strip ──────────────────────────────
                  const StoreBenefitsStrip(),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Top Store Header with Exit Back arrow, Title & Action Icons
  Widget _buildTopHeader(BuildContext context) {
    return ListenableBuilder(
      listenable: StoreController.instance,
      builder: (context, _) {
        final cartCount = StoreController.instance.cartCount;

        return Row(
          children: [
            // Exit Store Back Button
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onBackToMainApp ?? () => Navigator.maybePop(context),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: context.circularButtonBg,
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

            const SizedBox(width: 12),

            // Store Brand & Subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichText(
                    text: TextSpan(
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: context.textPrimary,
                        letterSpacing: -0.5,
                      ),
                      children: const [
                        TextSpan(text: 'Edukkit '),
                        TextSpan(
                          text: 'Store',
                          style: TextStyle(color: Color(0xFF5B50EC)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Learn • Build • Buy Tech',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            // Notification Bell
            IconButton(
              icon: Icon(
                Icons.notifications_none_rounded,
                color: context.buttonIconColor,
                size: 24,
              ),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'No new store notifications right now.',
                      style: GoogleFonts.plusJakartaSans(),
                    ),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: const Color(0xFF5B50EC),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
              },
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
                  onPressed: () => onSwitchTab?.call(2), // Switch to Cart tab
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
      },
    );
  }

  /// Reusable Section Header with Title and "View All >"
  Widget _buildSectionHeader({
    required BuildContext context,
    required String title,
    String? subtitle,
    required VoidCallback onViewAll,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: context.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        InkWell(
          onTap: onViewAll,
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'View All',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF5B50EC),
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: Color(0xFF5B50EC),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Compact Horizontal Category Scroller
  /// Short vertical height (~80dp), seamless horizontal scrolling across all 13 categories
  Widget _buildCompactCategoryShortcuts(
      BuildContext context, List<StoreCategory> categories) {
    final isDark = context.isDarkMode;

    return SizedBox(
      height: 82,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: categories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final cat = categories[index];
          return InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StoreCategoryProductsScreen(category: cat),
                ),
              );
            },
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: 64,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: isDark ? context.surfaceSubtleBg : cat.bgColor,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isDark ? context.borderColor : cat.color.withValues(alpha: 0.18),
                        width: 1.0,
                      ),
                    ),
                    child: Icon(
                      cat.icon,
                      color: cat.color,
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    cat.name,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Horizontal Product Card Carousel
  Widget _buildHorizontalProductList(List<StoreProduct> products) {
    return SizedBox(
      height: 280,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: products.length,
        separatorBuilder: (context, index) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          return StoreProductCard(
            product: products[index],
            width: 164,
          );
        },
      ),
    );
  }
}
