import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/core.dart';
import '../models/store_models.dart';
import '../controllers/store_controller.dart';
import '../store_product_detail_screen.dart';
import '../store_diy_kit_detail_screen.dart';

/// Reusable Product Card Component for Store Home, Grids & Carousels
class StoreProductCard extends StatefulWidget {
  final StoreProduct product;
  final double? width;
  final VoidCallback? onAddToCart;

  const StoreProductCard({
    super.key,
    required this.product,
    this.width,
    this.onAddToCart,
  });

  @override
  State<StoreProductCard> createState() => _StoreProductCardState();
}

class _StoreProductCardState extends State<StoreProductCard> {
  bool _isJustAdded = false;

  void _handleAdd(BuildContext context) {
    StoreController.instance.addToCart(widget.product);
    setState(() {
      _isJustAdded = true;
    });

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${widget.product.name} added to cart!',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF5B50EC),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(milliseconds: 1400),
      ),
    );

    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) {
        setState(() {
          _isJustAdded = false;
        });
      }
    });

    widget.onAddToCart?.call();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoreController.instance,
      builder: (context, _) {
        final isWishlisted = StoreController.instance.isWishlisted(widget.product.id);
        final isDark = context.isDarkMode;

        return Container(
          width: widget.width ?? 168,
          decoration: BoxDecoration(
            color: context.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: context.borderColor,
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: isDark ? const Color(0x28000000) : const Color(0x06000000),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
              const BoxShadow(
                color: Color(0x045B50EC),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                if (widget.product.categoryId == 'diy_kits' || widget.product.isDIYKit) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StoreDiyKitDetailScreen(
                        kit: widget.product,
                      ),
                    ),
                  );
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StoreProductDetailScreen(
                        product: widget.product,
                      ),
                    ),
                  );
                }
              },
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Upper Section (Badge + Wishlist + Image) ──
                    Container(
                      height: 114,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: isDark ? context.surfaceSubtleBg : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Full Fill Product Image
                          widget.product.images.isNotEmpty
                              ? Image.asset(
                                  widget.product.images.first,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Container(
                                    color: isDark ? context.surfaceSubtleBg : const Color(0xFFF1F5F9),
                                    child: const Center(
                                      child: Icon(
                                        Icons.developer_board_rounded,
                                        size: 44,
                                        color: Color(0xFF5B50EC),
                                      ),
                                    ),
                                  ),
                                )
                              : Container(
                                  color: isDark ? context.surfaceSubtleBg : const Color(0xFFF1F5F9),
                                  child: const Center(
                                    child: Icon(
                                      Icons.developer_board_rounded,
                                      size: 44,
                                      color: Color(0xFF5B50EC),
                                    ),
                                  ),
                                ),

                          // Subtle gradient overlay for badge & heart readability
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            height: 40,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black.withValues(alpha: 0.25),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Top-Left Badge (if any)
                          if (widget.product.badge != null)
                            Positioned(
                              top: 6,
                              left: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF5B50EC),
                                  borderRadius: BorderRadius.circular(6),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.15),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                                child: Text(
                                  widget.product.badge!,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            ),

                          // Top-Right Wishlist Heart
                          Positioned(
                            top: 6,
                            right: 6,
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () {
                                  StoreController.instance
                                      .toggleWishlist(widget.product.id);
                                },
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: (isDark ? context.surfaceBg : Colors.white).withValues(alpha: 0.9),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.12),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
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
                    ),

                    const SizedBox(height: 8),

                    // ── Product Title ──
                    Text(
                      widget.product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: context.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),

                    const SizedBox(height: 3),

                    // ── Rating & Reviews ──
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 14,
                          color: Color(0xFFF59E0B),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          widget.product.rating.toStringAsFixed(1),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: context.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            '(${widget.product.reviewCount})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: context.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 5),

                    // ── Price Row ──
                    Row(
                      children: [
                        Text(
                          '₹${widget.product.price.toInt()}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: context.textPrimary,
                            letterSpacing: -0.3,
                          ),
                        ),
                        if (widget.product.compareAtPrice != null) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '₹${widget.product.compareAtPrice!.toInt()}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: context.textSecondary,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),

                    const SizedBox(height: 8),

                    // ── Add to Cart Button ──
                    SizedBox(
                      width: double.infinity,
                      height: 32,
                      child: ElevatedButton(
                        onPressed: () => _handleAdd(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isJustAdded
                              ? const Color(0xFF059669)
                              : const Color(0xFF5B50EC),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _isJustAdded
                                  ? Icons.check_rounded
                                  : Icons.shopping_cart_outlined,
                              size: 13.5,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                _isJustAdded ? 'Added ✓' : 'Add to Cart',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

