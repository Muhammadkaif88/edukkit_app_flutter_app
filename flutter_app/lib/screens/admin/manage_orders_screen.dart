import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/core.dart';
import '../../services/api_service.dart';

/// Comprehensive Admin Screen to manage, search, inspect, and update Store Orders.
class ManageOrdersScreen extends StatefulWidget {
  const ManageOrdersScreen({super.key});

  @override
  State<ManageOrdersScreen> createState() => _ManageOrdersScreenState();
}

class _ManageOrdersScreenState extends State<ManageOrdersScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _orders = [];
  bool _isLoading = true;
  String _selectedStatusFilter = 'All';
  String _searchQuery = '';
  int _totalOrdersCount = 0;

  final List<String> _statusFilters = [
    'All',
    'Paid',
    'Processing',
    'Packed',
    'Shipped',
    'Delivered',
    'Cancelled',
  ];

  @override
  void initState() {
    super.initState();
    _fetchOrders();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchOrders() async {
    setState(() => _isLoading = true);
    try {
      final res = await _apiService.getAdminOrders(
        orderStatus: _selectedStatusFilter == 'All' ? null : _selectedStatusFilter.toUpperCase(),
        search: _searchQuery.isNotEmpty ? _searchQuery : null,
      );

      final List rawOrders = res['orders'] as List? ?? [];
      setState(() {
        _orders = rawOrders.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _totalOrdersCount = (res['total'] as num?)?.toInt() ?? _orders.length;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('[ManageOrdersScreen] Fetch error: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _onSearchChanged(String val) {
    setState(() => _searchQuery = val.trim());
    _fetchOrders();
  }

  void _onFilterSelected(String filter) {
    setState(() => _selectedStatusFilter = filter);
    _fetchOrders();
  }

  Future<void> _handleStatusUpdate(Map<String, dynamic> order, String nextStatus) async {
    final orderId = order['id']?.toString() ?? '';
    final trackingNumberCtrl = TextEditingController(
      text: order['tracking_number']?.toString() ?? '',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final isDark = ctx.isDarkMode;
        return AlertDialog(
          backgroundColor: ctx.cardBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Confirm Status Update',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: ctx.textPrimary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Change status of order $orderId to:',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: ctx.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _getStatusColor(nextStatus).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  nextStatus.toUpperCase(),
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: _getStatusColor(nextStatus),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (nextStatus == 'SHIPPED' || nextStatus == 'CONFIRMED' || nextStatus == 'PACKED') ...[
                Text(
                  'Tracking Number / Courier Ref:',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: ctx.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: trackingNumberCtrl,
                  decoration: InputDecoration(
                    hintText: 'e.g. EDK-TRK-748291 or SpeedPost ID',
                    filled: true,
                    fillColor: isDark ? ctx.surfaceSubtleBg : Colors.grey.shade100,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  style: TextStyle(fontSize: 13, color: ctx.textPrimary),
                ),
                const SizedBox(height: 8),
              ],
              Text(
                'Note: Customer will see this live in their order timeline.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                  color: ctx.textSecondary,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                'Cancel',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w700,
                  color: ctx.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _getStatusColor(nextStatus),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                'Update to $nextStatus',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      final res = await _apiService.updateAdminOrderStatus(
        orderId,
        nextStatus,
        trackingNumber: trackingNumberCtrl.text.trim().isNotEmpty
            ? trackingNumberCtrl.text.trim()
            : null,
      );

      if (!mounted) return;

      if (res['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF059669),
            content: Text('Order $orderId updated to $nextStatus successfully!'),
          ),
        );
        _fetchOrders();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFE11D48),
            content: Text(res['error']?.toString() ?? 'Failed to update status.'),
          ),
        );
      }
    }
  }

  void _showOrderDetailSheet(Map<String, dynamic> order) {
    final id = order['id']?.toString() ?? '';
    final orderStatus = (order['order_status'] ?? '').toString().toUpperCase();
    final paymentStatus = (order['payment_status'] ?? '').toString().toUpperCase();
    final customerName = order['customer_name'] ?? 'Customer';
    final customerEmail = order['customer_email'] ?? '';
    final customerPhone = order['customer_phone'] ?? '';
    final totalPayable = (order['total_payable'] as num?)?.toDouble() ?? 0.0;
    final itemsTotal = (order['items_total'] as num?)?.toDouble() ?? 0.0;
    final deliveryFee = (order['delivery_fee'] as num?)?.toDouble() ?? 0.0;
    final trackingNumber = order['tracking_number']?.toString() ?? 'Not Generated Yet';
    final cfPaymentId = order['cashfree_payment_id']?.toString() ?? 'N/A';
    final payMethod = order['payment_method']?.toString() ?? 'Cashfree Online';
    final items = (order['items'] as List?) ?? [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(ctx).size.height * 0.85,
          decoration: BoxDecoration(
            color: ctx.cardBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Sheet Drag Handle
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: ctx.borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Title
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Order Details',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: ctx.textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: ctx.buttonIconColor),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),

              const Divider(height: 1),

              // Content
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    // Order Header Info
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          id,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: ctx.textPrimary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getStatusColor(orderStatus).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            orderStatus,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: _getStatusColor(orderStatus),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Customer Details Card
                    _buildSectionCard(
                      ctx,
                      title: 'Customer Information',
                      icon: Icons.person_outline,
                      children: [
                        _buildInfoRow(ctx, 'Name', customerName),
                        _buildInfoRow(ctx, 'Email', customerEmail),
                        _buildInfoRow(ctx, 'Phone', customerPhone),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Shipping Address Card
                    _buildSectionCard(
                      ctx,
                      title: 'Shipping Address',
                      icon: Icons.location_on_outlined,
                      children: [
                        Text(
                          _formatAddress(order['shipping_address']),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            color: ctx.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Items List Card
                    _buildSectionCard(
                      ctx,
                      title: 'Ordered Items (${items.length})',
                      icon: Icons.shopping_bag_outlined,
                      children: [
                        ...items.map((item) {
                          final iMap = item is Map ? item : {};
                          final name = iMap['name'] ?? iMap['name_snapshot'] ?? 'Item';
                          final qty = iMap['quantity'] ?? 1;
                          final price = iMap['unit_price'] ?? iMap['price'] ?? 0.0;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '$name × $qty',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: ctx.textPrimary,
                                    ),
                                  ),
                                ),
                                Text(
                                  '₹${(price * qty).toStringAsFixed(0)}',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: ctx.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        const Divider(height: 20),
                        _buildInfoRow(ctx, 'Items Total', '₹${itemsTotal.toStringAsFixed(0)}'),
                        _buildInfoRow(ctx, 'Delivery Fee', '₹${deliveryFee.toStringAsFixed(0)}'),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total Paid',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: ctx.textPrimary,
                              ),
                            ),
                            Text(
                              '₹${totalPayable.toStringAsFixed(0)}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFF5B50EC),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Payment & Tracking Meta
                    _buildSectionCard(
                      ctx,
                      title: 'Payment & Logistics',
                      icon: Icons.local_shipping_outlined,
                      children: [
                        _buildInfoRow(ctx, 'Payment Status', paymentStatus),
                        _buildInfoRow(ctx, 'Payment Method', payMethod),
                        _buildInfoRow(ctx, 'Cashfree Ref', cfPaymentId),
                        _buildInfoRow(ctx, 'Tracking Number', trackingNumber),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Status Advancement Buttons
                    Text(
                      'Advance Order Lifecycle',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: ctx.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),

                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (orderStatus == 'PAID') ...[
                          _buildActionChip(ctx, 'Mark as Processing', 'PROCESSING', () {
                            Navigator.pop(ctx);
                            _handleStatusUpdate(order, 'PROCESSING');
                          }),
                        ],
                        if (orderStatus == 'CONFIRMED' || orderStatus == 'PROCESSING') ...[
                          _buildActionChip(ctx, 'Mark as Packed', 'PACKED', () {
                            Navigator.pop(ctx);
                            _handleStatusUpdate(order, 'PACKED');
                          }),
                        ],
                        if (orderStatus == 'PACKED') ...[
                          _buildActionChip(ctx, 'Mark as Shipped', 'SHIPPED', () {
                            Navigator.pop(ctx);
                            _handleStatusUpdate(order, 'SHIPPED');
                          }),
                        ],
                        if (orderStatus == 'SHIPPED') ...[
                          _buildActionChip(ctx, 'Mark as Delivered', 'DELIVERED', () {
                            Navigator.pop(ctx);
                            _handleStatusUpdate(order, 'DELIVERED');
                          }),
                        ],
                        if (orderStatus != 'DELIVERED' && orderStatus != 'CANCELLED') ...[
                          _buildActionChip(ctx, 'Cancel Order', 'CANCELLED', () {
                            Navigator.pop(ctx);
                            _handleStatusUpdate(order, 'CANCELLED');
                          }, isDanger: true),
                        ],
                      ],
                    ),

                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActionChip(
    BuildContext context,
    String label,
    String targetStatus,
    VoidCallback onTap, {
    bool isDanger = false,
  }) {
    final color = isDanger ? const Color(0xFFE11D48) : _getStatusColor(targetStatus);
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: Icon(
        isDanger ? Icons.cancel_outlined : Icons.arrow_forward_rounded,
        size: 16,
      ),
      label: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
        ),
      ),
      onPressed: onTap,
    );
  }

  Widget _buildSectionCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.isDarkMode ? context.surfaceSubtleBg : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: const Color(0xFF5B50EC)),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: context.textSecondary,
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: context.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatAddress(dynamic rawAddr) {
    if (rawAddr is Map) {
      final name = rawAddr['fullName'] ?? rawAddr['full_name'] ?? '';
      final phone = rawAddr['phone'] ?? '';
      final line1 = rawAddr['addressLine1'] ?? rawAddr['address_line1'] ?? '';
      final line2 = rawAddr['addressLine2'] ?? rawAddr['address_line2'] ?? '';
      final city = rawAddr['city'] ?? '';
      final state = rawAddr['state'] ?? '';
      final pin = rawAddr['postalCode'] ?? rawAddr['postal_code'] ?? '';
      return [
        if (name.isNotEmpty) name,
        if (phone.isNotEmpty) 'Phone: $phone',
        if (line1.isNotEmpty) line1,
        if (line2.isNotEmpty) line2,
        if (city.isNotEmpty && state.isNotEmpty) '$city, $state $pin',
      ].join('\n');
    }
    if (rawAddr is String && rawAddr.isNotEmpty) return rawAddr;
    return 'No shipping address provided';
  }

  Color _getStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'DELIVERED':
        return const Color(0xFF059669); // Green
      case 'SHIPPED':
        return const Color(0xFF0284C7); // Blue
      case 'PACKED':
      case 'CONFIRMED':
      case 'PROCESSING':
      case 'PAID':
        return const Color(0xFFD97706); // Amber / Orange
      case 'CANCELLED':
      case 'PAYMENT_FAILED':
        return const Color(0xFFE11D48); // Red
      default:
        return const Color(0xFF6B7280); // Gray
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: const Color(0xFF5D3AC8),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Store Order Management',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            Text(
              '$_totalOrdersCount Total Orders',
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search Order ID, Customer, Phone, or Tracking ID...',
                hintStyle: TextStyle(fontSize: 13, color: context.textSecondary),
                prefixIcon: const Icon(Icons.search_rounded, size: 20, color: Color(0xFF5D3AC8)),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: context.cardBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: context.borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: context.borderColor),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
              style: TextStyle(fontSize: 13.5, color: context.textPrimary),
            ),
          ),

          // Status Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: _statusFilters.map((filter) {
                final isSelected = _selectedStatusFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filter),
                    selected: isSelected,
                    onSelected: (val) {
                      if (val) _onFilterSelected(filter);
                    },
                    selectedColor: const Color(0xFF5D3AC8),
                    backgroundColor: isDark ? context.cardBg : Colors.white,
                    side: BorderSide(
                      color: isSelected ? const Color(0xFF5D3AC8) : context.borderColor,
                    ),
                    labelStyle: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected ? Colors.white : context.textSecondary,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 6),

          // Orders List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF5D3AC8)))
                : RefreshIndicator(
                    color: const Color(0xFF5D3AC8),
                    onRefresh: _fetchOrders,
                    child: _orders.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            children: [
                              SizedBox(
                                height: MediaQuery.of(context).size.height * 0.4,
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.inbox_outlined, size: 50, color: context.textSecondary),
                                      const SizedBox(height: 12),
                                      Text(
                                        'No orders found matching filter',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          color: context.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
                            itemCount: _orders.length,
                            separatorBuilder: (context, index) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final order = _orders[index];
                              return _buildOrderListItem(context, order);
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderListItem(BuildContext context, Map<String, dynamic> order) {
    final isDark = context.isDarkMode;
    final id = order['id']?.toString() ?? '';
    final orderStatus = (order['order_status'] ?? '').toString().toUpperCase();
    final paymentStatus = (order['payment_status'] ?? '').toString().toUpperCase();
    final customerName = order['customer_name'] ?? 'Customer';
    final customerEmail = order['customer_email'] ?? '';
    final totalPayable = (order['total_payable'] as num?)?.toDouble() ?? 0.0;
    final trackingNumber = order['tracking_number']?.toString();
    final items = (order['items'] as List?) ?? [];
    final itemsSummary = items
        .map((i) => '${(i is Map ? i['name'] ?? i['name_snapshot'] : 'Item')} × ${(i is Map ? i['quantity'] : 1)}')
        .join(', ');

    return Card(
      elevation: 0,
      color: context.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: context.borderColor, width: 1.2),
      ),
      child: InkWell(
        onTap: () => _showOrderDetailSheet(order),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: ID + Status Badges
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    id,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      color: context.textPrimary,
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _getStatusColor(paymentStatus).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          paymentStatus,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: _getStatusColor(paymentStatus),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _getStatusColor(orderStatus).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          orderStatus,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: _getStatusColor(orderStatus),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Customer info
              Text(
                '$customerName  •  $customerEmail',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: context.textSecondary,
                ),
              ),

              if (itemsSummary.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  itemsSummary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: context.textSecondary,
                  ),
                ),
              ],

              const Divider(height: 18),

              // Bottom Row: Total & Action
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Payable',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: context.textSecondary,
                        ),
                      ),
                      Text(
                        '₹${totalPayable.toStringAsFixed(0)}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF5B50EC),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      if (trackingNumber != null && trackingNumber.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: isDark ? context.surfaceSubtleBg : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            trackingNumber,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: context.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5D3AC8),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () => _showOrderDetailSheet(order),
                        child: Text(
                          'Manage →',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
