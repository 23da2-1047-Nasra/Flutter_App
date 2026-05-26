import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/cart_service.dart';
import '../services/store_data_service.dart';
import '../widgets/home/modern_bottom_nav.dart';
import 'account_settings_screen.dart';
import 'perfect/perfect_home_tab.dart';
import 'store_screen.dart';
import 'wishlist_screen.dart';

class PerfectHomeScreen extends StatefulWidget {
  const PerfectHomeScreen({super.key});

  @override
  State<PerfectHomeScreen> createState() => _PerfectHomeScreenState();
}

class _PerfectHomeScreenState extends State<PerfectHomeScreen>
    with TickerProviderStateMixin {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<CartService>(context, listen: false).loadCart();
      StoreDataService().ensureSeedData();
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartService = Provider.of<CartService>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          PerfectHomeTab(),
          StoreScreen(),
          WishlistScreen(),
          AccountSettingsScreen(),
        ],
      ),
      bottomNavigationBar: ModernBottomNav(
        currentIndex: _currentIndex,
        onNavigationChanged: (index) {
          setState(() => _currentIndex = index);
        },
      ),
    );
  }
}
