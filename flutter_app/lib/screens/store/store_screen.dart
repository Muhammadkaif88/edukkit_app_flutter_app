import 'package:flutter/material.dart';
import 'store_home_tab.dart';
import 'store_categories_tab.dart';
import 'store_cart_tab.dart';
import 'store_orders_tab.dart';
import 'store_account_tab.dart';
import 'widgets/store_bottom_nav_bar.dart';
import '../../core/core.dart';

/// Root Store Shell providing a dedicated shopping experience
/// with its own 5-tab StoreBottomNavigationBar and back navigation handling.
class StoreScreen extends StatefulWidget {
  final int initialTab;
  final VoidCallback? onExitStore;

  const StoreScreen({
    super.key,
    this.initialTab = 0,
    this.onExitStore,
  });

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab;
  }

  void _onTabTapped(int index) {
    if (index == _currentIndex) return;
    setState(() {
      _currentIndex = index;
    });
  }

  void _exitStore() {
    if (widget.onExitStore != null) {
      widget.onExitStore!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      StoreHomeTab(
        onBackToMainApp: _exitStore,
        onSwitchTab: _onTabTapped,
      ),
      StoreCategoriesTab(
        onBackToHome: () => _onTabTapped(0),
      ),
      StoreCartTab(
        onBackToHome: () => _onTabTapped(0),
        onStartShopping: () => _onTabTapped(0),
      ),
      StoreOrdersTab(
        onBackToHome: () => _onTabTapped(0),
        onStartShopping: () => _onTabTapped(0),
      ),
      StoreAccountTab(
        onBackToHome: () => _onTabTapped(0),
        onSwitchTab: _onTabTapped,
      ),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        // If not on Store Home tab, navigate back to Store Home tab first
        if (_currentIndex != 0) {
          setState(() {
            _currentIndex = 0;
          });
        } else {
          _exitStore();
        }
      },
      child: Scaffold(
        backgroundColor: context.scaffoldBg,
        extendBody: true,
        body: IndexedStack(
          index: _currentIndex,
          children: pages,
        ),
        bottomNavigationBar: StoreBottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
        ),
      ),
    );
  }
}
