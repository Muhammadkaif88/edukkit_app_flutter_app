import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/core.dart';
import 'models/store_models.dart';
import 'controllers/store_controller.dart';
import 'services/delivery_fee_service.dart';
import 'store_add_edit_address_screen.dart';

/// Dedicated Saved Addresses Management Screen (Amazon / Flipkart-style with Edukkit Design)
class StoreSavedAddressesScreen extends StatelessWidget {
  final bool isSelectionMode;
  final String? selectedAddressId;
  final ValueChanged<StoreAddress>? onSelectAddress;

  const StoreSavedAddressesScreen({
    super.key,
    this.isSelectionMode = false,
    this.selectedAddressId,
    this.onSelectAddress,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return ListenableBuilder(
      listenable: StoreController.instance,
      builder: (context, _) {
        final addresses = StoreController.instance.addresses;

        return Scaffold(
          backgroundColor: context.scaffoldBg,
          appBar: AppBar(
            elevation: 0,
            backgroundColor: context.surfaceBg,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: context.buttonIconColor,
                size: 20,
              ),
              onPressed: () => Navigator.maybePop(context),
            ),
            title: Text(
              'Saved Addresses',
              style: GoogleFonts.plusJakartaSans(
                color: context.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            centerTitle: true,
            actions: [
              TextButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const StoreAddEditAddressScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.add_rounded,
                    size: 18, color: Color(0xFF5B50EC)),
                label: Text(
                  'Add',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF5B50EC),
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: addresses.isEmpty
              ? _buildEmptyState(context)
              : SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Subtitle
                      Text(
                        'Manage your delivery addresses',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Addresses List
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: addresses.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          final address = addresses[index];
                          final isCurrent = isSelectionMode
                              ? (selectedAddressId == address.id ||
                                  (selectedAddressId == null &&
                                      address.isDefault))
                              : address.isDefault;

                          return _buildAddressCard(
                              context, address, isCurrent);
                        },
                      ),

                      const SizedBox(height: 20),

                      // + Add New Address Bottom Button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const StoreAddEditAddressScreen(),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                                color: Color(0xFF5B50EC), width: 1.4),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            backgroundColor: isDark ? context.cardBg : Colors.white,
                          ),
                          icon: const Icon(Icons.add_location_alt_outlined,
                              color: Color(0xFF5B50EC), size: 20),
                          label: Text(
                            '+ Add New Address',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF5B50EC),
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
  }

  /// Individual Saved Address Card
  Widget _buildAddressCard(
      BuildContext context, StoreAddress address, bool isCurrent) {
    final isDark = context.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: address.isDefault
              ? const Color(0xFF5B50EC)
              : context.borderColor,
          width: address.isDefault ? 1.6 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: address.isDefault
                ? const Color(0xFF5B50EC).withValues(alpha: 0.08)
                : (isDark ? const Color(0x28000000) : const Color(0x06000000)),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Label Pill + Default Badge + More Menu
            Row(
              children: [
                // Address Label Pill (Home, Work, etc.)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark ? context.surfaceSubtleBg : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _getLabelIcon(address.label),
                        size: 13,
                        color: context.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        address.displayLabel.toUpperCase(),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          color: context.textPrimary,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // Default Address Indicator
                if (address.isDefault) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3.5),
                    decoration: BoxDecoration(
                      color: isDark ? context.surfaceSubtleBg : const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: const Color(0xFF5B50EC).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 12,
                          color: Color(0xFF5B50EC),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'DEFAULT',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF5B50EC),
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                ],

                // Delivery Fee Badge (Kerala ₹70 / Outside Kerala ₹100)
                Builder(
                  builder: (context) {
                    final feeResult = DeliveryFeeService.calculate(address);
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: feeResult.isKerala
                            ? (isDark ? const Color(0x20059669) : const Color(0xFFECFDF5))
                            : (isDark ? context.surfaceSubtleBg : const Color(0xFFF1F5F9)),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '₹${feeResult.amount.toInt()} Delivery',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: feeResult.isKerala
                              ? const Color(0xFF059669)
                              : context.textSecondary,
                        ),
                      ),
                    );
                  },
                ),

                const Spacer(),

                // More Options Menu (Set as Default, Edit, Delete)
                PopupMenuButton<String>(
                  icon: Icon(
                    Icons.more_vert_rounded,
                    color: context.textSecondary,
                    size: 20,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  onSelected: (val) {
                    if (val == 'default') {
                      StoreController.instance.setDefaultAddress(address.id);
                    } else if (val == 'edit') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              StoreAddEditAddressScreen(address: address),
                        ),
                      );
                    } else if (val == 'delete') {
                      _showDeleteConfirmation(context, address);
                    }
                  },
                  itemBuilder: (context) => [
                    if (!address.isDefault)
                      const PopupMenuItem(
                        value: 'default',
                        child: Row(
                          children: [
                            Icon(Icons.check_circle_outline_rounded,
                                size: 18, color: Color(0xFF5B50EC)),
                            SizedBox(width: 10),
                            Text('Set as Default'),
                          ],
                        ),
                      ),
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined,
                              size: 18, color: context.textPrimary),
                          const SizedBox(width: 10),
                          const Text('Edit Address'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              size: 18, color: Color(0xFFE11D48)),
                          SizedBox(width: 10),
                          Text(
                            'Delete',
                            style: TextStyle(color: Color(0xFFE11D48)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Full Name
            Text(
              address.fullName,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
              ),
            ),

            const SizedBox(height: 4),

            // Street & House Address
            Text(
              address.addressLine1,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: context.textPrimary,
                height: 1.35,
              ),
            ),
            if (address.addressLine2 != null &&
                address.addressLine2!.trim().isNotEmpty)
              Text(
                address.addressLine2!,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: context.textPrimary,
                  height: 1.35,
                ),
              ),
            if (address.landmark != null &&
                address.landmark!.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  'Landmark: ${address.landmark}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: context.textSecondary,
                  ),
                ),
              ),

            // City, State, PIN, Country
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                '${address.city}, ${address.state} - ${address.postalCode}, ${address.country}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Phone
            Row(
              children: [
                Icon(
                  Icons.phone_outlined,
                  size: 14,
                  color: context.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  'Phone: ${address.phone}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            Divider(height: 1, color: context.borderColor),

            const SizedBox(height: 10),

            // Card Bottom Actions
            Row(
              children: [
                // Edit Button
                TextButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            StoreAddEditAddressScreen(address: address),
                      ),
                    );
                  },
                  icon: const Icon(Icons.edit_rounded,
                      size: 15, color: Color(0xFF5B50EC)),
                  label: Text(
                    'Edit',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF5B50EC),
                    ),
                  ),
                ),

                const Spacer(),

                // Checkout Mode: Use This Address Button
                if (isSelectionMode)
                  ElevatedButton(
                    onPressed: () {
                      onSelectAddress?.call(address);
                      Navigator.pop(context, address);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5B50EC),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                    ),
                    child: Text(
                      'Use This Address',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  )
                else if (!address.isDefault)
                  TextButton(
                    onPressed: () {
                      StoreController.instance.setDefaultAddress(address.id);
                    },
                    child: Text(
                      'Set as Default',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: context.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Empty State Widget
  Widget _buildEmptyState(BuildContext context) {
    final isDark = context.isDarkMode;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: isDark ? context.surfaceSubtleBg : const Color(0xFFEEF2FF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.location_off_rounded,
                size: 56,
                color: Color(0xFF5B50EC),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No saved addresses yet',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Add an address for faster and smoother checkout.',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: context.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const StoreAddEditAddressScreen(),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5B50EC),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              icon: const Icon(Icons.add_location_alt_rounded,
                  color: Colors.white, size: 18),
              label: Text(
                '+ Add New Address',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Delete Confirmation Dialog
  void _showDeleteConfirmation(BuildContext context, StoreAddress address) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.delete_outline_rounded,
                color: Color(0xFFE11D48), size: 24),
            const SizedBox(width: 8),
            Text(
              'Delete this address?',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
              ),
            ),
          ],
        ),
        content: Text(
          address.isDefault
              ? 'This is currently your default delivery address. Deleting it will permanently remove it from your account.'
              : 'This address will be permanently removed from your saved addresses.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13.5,
            color: context.textSecondary,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(
              'Cancel',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                color: context.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              StoreController.instance.deleteAddress(address.id);
              Navigator.pop(dialogCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Address removed.',
                    style: GoogleFonts.plusJakartaSans(),
                  ),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: const Color(0xFF0F172A),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Delete',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getLabelIcon(String label) {
    switch (label.toLowerCase()) {
      case 'home':
        return Icons.home_rounded;
      case 'work':
      case 'office':
        return Icons.work_rounded;
      case 'hostel':
        return Icons.hotel_rounded;
      case 'parents':
        return Icons.family_restroom_rounded;
      default:
        return Icons.location_on_rounded;
    }
  }
}

