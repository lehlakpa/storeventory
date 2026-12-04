import 'package:flutter/material.dart';

import '../../widgets/custom_bottom_nav_bar.dart';
import '../home/home_screen.dart';
import '../sales/record_sale_screen.dart';
import '../sales/scan_sale_products_screen.dart';
import '../sales/sales_screen.dart';
import '../settings/settings_screen.dart';
import '../settings/profile_screen.dart';
import '../stocks/stock_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int currentIndex = 0;

  void _showSales() => setState(() => currentIndex = 2);

  Future<void> _scanForReceipt() async {
    final cart = await Navigator.push<List<MapEntry<String, int>>>(
      context,
      MaterialPageRoute(builder: (_) => const ScanSaleProductsScreen()),
    );
    if (!mounted || cart == null || cart.isEmpty) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            RecordSaleScreen(cart: cart, onDeletedNavigateToSales: _showSales),
      ),
    );
  }

  List<Widget> get pages => [
    HomeScreen(
      onViewInventory: () => setState(() => currentIndex = 1),
      onViewSales: () => setState(() => currentIndex = 2),
      onOpenProfile: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfileScreen()),
      ),
    ),
    StockScreen(onShowSales: _showSales),
    const SalesScreen(),
    const SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: IndexedStack(index: currentIndex, children: pages),
      bottomNavigationBar: SafeArea(
        top: false,
        child: CustomBottomNavBar(
          currentIndex: currentIndex,
          onTap: (index) {
            setState(() => currentIndex = index);
          },
          onScanPressed: _scanForReceipt,
        ),
      ),
    );
  }
}
