import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/core.dart';
import 'models/store_models.dart';
import 'controllers/store_controller.dart';
import 'store_order_detail_screen.dart';

/// Store My Orders Tab Screen
class StoreOrdersTab extends StatefulWidget {
  final VoidCallback? onBackToHome;
  final VoidCallback? onStartShopping;

  const StoreOrdersTab({
    super.key,
    this.onBackToHome,
    this.onStartShopping,
  });

  @override
  State<StoreOrdersTab> createState() => _StoreOrdersTabState();
}

class _StoreOrdersTabState extends State<StoreOrdersTab> {
  String _selectedFilter = 'All';

  final List<String> _filters = [
    'All',
    'Processing',
    'Shipped',
    'Delivered',
    'Cancelled',
  ];

  @override
  void initState() {
    super.initState();
    // Load fresh backend orders on mount
    StoreController.instance.loadMyOrders();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return ListenableBuilder(
      listenable: StoreController.instance,
      builder: (context, _) {
        final orders = StoreController.instance.orders;

        final filteredOrders = orders.where((o) {
          if (_selectedFilter == 'All') return true;
          if (_selectedFilter == 'Processing') {
            return o.status == OrderStatus.orderPlaced ||
                o.status == OrderStatus.confirmed ||
                o.status == OrderStatus.packed;
          }
          if (_selectedFilter == 'Shipped') {
            return o.status == OrderStatus.shipped;
          }
          if (_selectedFilter == 'Delivered') {
            return o.status == OrderStatus.delivered;
          }
          if (_selectedFilter == 'Cancelled') {
            return o.status == OrderStatus.cancelled;
          }
          return true;
        }).toList();

        return Scaffold(
          backgroundColor: context.scaffoldBg,
          body: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Top Header ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Row(
                    children: [
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: widget.onBackToHome ??
                              () => Navigator.maybePop(context),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: context.circularButtonBg,
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: context.borderColor),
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
                      Text(
                        'My Orders',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: context.textPrimary,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Filter Chips ──
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Row(
                    children: _filters.map((filter) {
                      final isSelected = _selectedFilter == filter;

                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(filter),
                          selected: isSelected,
                          onSelected: (val) {
                            if (val) setState(() => _selectedFilter = filter);
                          },
                          selectedColor: const Color(0xFF5B50EC),
                          backgroundColor: isDark ? context.cardBg : Colors.white,
                          side: BorderSide(
                            color: isSelected
                                ? const Color(0xFF5B50EC)
                                : context.borderColor,
                          ),
                          labelStyle: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : context.textSecondary,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 8),

                // ── Orders List with Pull-to-Refresh ──
                Expanded(
                  child: RefreshIndicator(
                    color: const Color(0xFF5B50EC),
                    onRefresh: () => StoreController.instance.loadMyOrders(),
                    child: filteredOrders.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(
                                parent: BouncingScrollPhysics()),
                            children: [
                              SizedBox(
                                height: MediaQuery.of(context).size.height * 0.5,
                                child: _buildEmptyState(context),
                              ),
                            ],
                          )
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(
                                parent: BouncingScrollPhysics()),
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                            itemCount: filteredOrders.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final order = filteredOrders[index];
                              return _buildOrderCard(context, order);
                            },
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

  Widget _buildEmptyState(BuildContext context) {
    final isDark = context.isDarkMode;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: isDark ? context.surfaceSubtleBg : const Color(0xFFEEF2FF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                size: 40,
                color: Color(0xFF5B50EC),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No orders found',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'You have no $_selectedFilter orders placed yet.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: context.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderCard(BuildContext context, StoreOrder order) {
    final isDark = context.isDarkMode;
    final itemsSummary = order.items
        .map((i) => '${i.product.name} × ${i.quantity}')
        .join(', ');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x28000000) : const Color(0x04000000),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                order.id,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                ),
              ),
              const Spacer(),
              // Payment Status Badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                decoration: BoxDecoration(
                  color: order.paymentStatus.displayColor
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  order.paymentStatus.displayName.toUpperCase(),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    color: order.paymentStatus.displayColor,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              // Fulfillment Status Badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(
                  color: order.statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  order.statusText,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: order.statusColor,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          // Date
          Text(
            '${order.date.day}/${order.date.month}/${order.date.year}',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: context.textSecondary,
            ),
          ),

          const SizedBox(height: 10),

          // Items summary
          Text(
            itemsSummary,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: context.textPrimary,
              height: 1.3,
            ),
          ),

          Divider(height: 20, color: context.borderColor),

          // Total & View Order CTA
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: context.textSecondary,
                    ),
                  ),
                  Text(
                    '₹${order.total.toInt()}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: context.textPrimary,
                    ),
                  ),
                ],
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StoreOrderDetailScreen(order: order),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark ? context.surfaceSubtleBg : const Color(0xFFEEF2FF),
                  foregroundColor: const Color(0xFF5B50EC),
                  elevation: 0,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'View Order',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

