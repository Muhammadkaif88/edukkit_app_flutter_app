import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/core.dart';
import '../../../providers/settings_provider.dart';
import '../controllers/store_controller.dart';

/// Item definition for Store-specific bottom navigation bar
class StoreNavItem {
  final String key;
  final String label;
  final IconData activeIcon;
  final IconData inactiveIcon;
  final bool isCart;

  const StoreNavItem({
    required this.key,
    required this.label,
    required this.activeIcon,
    required this.inactiveIcon,
    this.isCart = false,
  });
}

/// Floating, Dedicated Store Bottom Navigation Bar with Full Dark Mode Support
class StoreBottomNavigationBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const StoreBottomNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const List<StoreNavItem> items = [
    StoreNavItem(
      key: 'home',
      label: 'Home',
      activeIcon: Icons.home_rounded,
      inactiveIcon: Icons.home_outlined,
    ),
    StoreNavItem(
      key: 'categories',
      label: 'Categories',
      activeIcon: Icons.grid_view_rounded,
      inactiveIcon: Icons.grid_view_outlined,
    ),
    StoreNavItem(
      key: 'cart',
      label: 'Cart',
      activeIcon: Icons.shopping_cart_rounded,
      inactiveIcon: Icons.shopping_cart_outlined,
      isCart: true,
    ),
    StoreNavItem(
      key: 'orders',
      label: 'Orders',
      activeIcon: Icons.inventory_2_rounded,
      inactiveIcon: Icons.inventory_2_outlined,
    ),
    StoreNavItem(
      key: 'account',
      label: 'Account',
      activeIcon: Icons.person_rounded,
      inactiveIcon: Icons.person_outline_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final effectiveBottomInset = bottomInset > 0 ? bottomInset : 0.0;

    return ListenableBuilder(
      listenable: StoreController.instance,
      builder: (context, _) {
        final cartCount = StoreController.instance.cartCount;

        return Container(
          color: Colors.transparent,
          padding: EdgeInsets.fromLTRB(16, 0, 16, 12 + effectiveBottomInset),
          child: Container(
            height: 66,
            decoration: BoxDecoration(
              color: context.surfaceBg,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: context.borderColor,
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: isDark ? const Color(0x33000000) : const Color(0x18000000),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: isDark ? const Color(0x1E5B50EC) : const Color(0x0A5B50EC),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  final isSelected = index == currentIndex;

                  return Expanded(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => onTap(index),
                        splashColor: const Color(0x155B50EC),
                        highlightColor: Colors.transparent,
                        borderRadius: BorderRadius.circular(18),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Icon with optional badge
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Icon(
                                  isSelected ? item.activeIcon : item.inactiveIcon,
                                  size: 22,
                                  color: isSelected
                                      ? const Color(0xFF5B50EC)
                                      : context.textSecondary,
                                ),
                                if (item.isCart && cartCount > 0)
                                  Positioned(
                                    top: -6,
                                    right: -9,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF5B50EC),
                                        shape: BoxShape.circle,
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 16,
                                        minHeight: 16,
                                      ),
                                      child: Center(
                                        child: Text(
                                          cartCount > 99 ? '99+' : '$cartCount',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800,
                                            height: 1.0,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 3),

                            // Label Text
                            Builder(
                              builder: (context) {
                                String displayLabel = item.label;
                                try {
                                  final settings = Provider.of<SettingsProvider>(context, listen: true);
                                  displayLabel = settings.tr(item.key);
                                } catch (_) {}
                                return Text(
                                  displayLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10.0,
                                    fontWeight: isSelected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: isSelected
                                        ? const Color(0xFF5B50EC)
                                        : context.textSecondary,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        );
      },
    );
  }
}
