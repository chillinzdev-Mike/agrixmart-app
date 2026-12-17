import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../state/stores.dart';
import 'account_screen.dart';
import 'cart_screen.dart';
import 'categories_screen.dart';
import 'home_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  late final NavState _nav;

  @override
  void initState() {
    super.initState();
    _nav = context.read<NavState>();
    _nav.addListener(_onNav);
  }

  void _onNav() {
    if (_nav.index == 2) context.read<CartState>().sync(); // refresh prices/stock when the cart opens
  }

  @override
  void dispose() {
    _nav.removeListener(_onNav);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavState>();
    final count = context.select<CartState, int>((c) => c.count);
    return Scaffold(
      body: IndexedStack(index: nav.index, children: const [HomeScreen(), CategoriesScreen(), CartScreen(), AccountScreen()]),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.hair))),
        child: NavigationBar(
          height: 66,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          indicatorColor: AppColors.brandLight,
          selectedIndex: nav.index,
          onDestinationSelected: nav.go,
          labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
              fontSize: 11, fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
              color: s.contains(WidgetState.selected) ? AppColors.brand : AppColors.muted)),
          destinations: [
            const NavigationDestination(
                icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded, color: AppColors.brand), label: 'Home'),
            const NavigationDestination(
                icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view_rounded, color: AppColors.brand), label: 'Categories'),
            NavigationDestination(
              icon: Badge(isLabelVisible: count > 0, label: Text('$count'), backgroundColor: AppColors.brand,
                  child: const Icon(Icons.shopping_bag_outlined)),
              selectedIcon: Badge(isLabelVisible: count > 0, label: Text('$count'), backgroundColor: AppColors.brand,
                  child: const Icon(Icons.shopping_bag_rounded, color: AppColors.brand)),
              label: 'Cart',
            ),
            const NavigationDestination(
                icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person_rounded, color: AppColors.brand), label: 'Account'),
          ],
        ),
      ),
    );
  }
}
