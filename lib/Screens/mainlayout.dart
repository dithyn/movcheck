import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:movcheck/Screens/Homescreen.dart';
import 'package:movcheck/Screens/Searchpage.dart';
import 'package:movcheck/Screens/Wishlist.dart';
import 'package:movcheck/Screens/Accounts.dart';
import 'package:movcheck/Screens/categories_page.dart';
import 'package:movcheck/providers/theme_provider.dart';
import 'package:provider/provider.dart';

class Mainlayout extends StatefulWidget {
  const Mainlayout({super.key});
  @override
  State<Mainlayout> createState() => _Layoutstate();
}

class _Layoutstate extends State<Mainlayout> {
  int _selectedIndex = 0;

  static const List<Widget> _pages = <Widget>[
    HomeScreen(),
    SearchPage(),
    CategoriesPage(),
    WishlistPage(),
    AccountPage(),
  ];

  void _onItemTapped(int index) => setState(() => _selectedIndex = index);

  IconData _getFallbackIcon(int index) {
    switch (index) {
      case 0:
        return Icons.home_rounded;
      case 1:
        return Icons.search_rounded;
      case 2:
        return Icons.grid_view_rounded;
      case 3:
        return Icons.favorite_rounded;
      case 4:
        return Icons.person_rounded;
      default:
        return Icons.circle;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          _pages.elementAt(_selectedIndex),
          Align(alignment: Alignment.bottomCenter, child: _buildNavBar()),
        ],
      ),
    );
  }

  Widget _buildNavBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = context.watch<ThemeProvider>().accent;
    final width = MediaQuery.of(context).size.width - 40;
    final itemWidth = width / 5;

    return Container(
      height: 68,
      width: width,
      margin: const EdgeInsets.only(bottom: 20, left: 20, right: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF161728).withValues(alpha: 0.85)
                  : Colors.white.withValues(alpha: 0.90),
              borderRadius: BorderRadius.circular(34),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : Colors.black.withValues(alpha: 0.06),
                width: 1,
              ),
              boxShadow: isDark
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.40),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 1),
                      ),
                    ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 270),
                  curve: Curves.easeInOutCubic,
                  left: _selectedIndex * itemWidth + 6,
                  top: 8,
                  height: 52,
                  width: itemWidth - 12,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      color: isDark
                          ? accent.primary.withValues(alpha: 0.20)
                          : accent.primary.withValues(alpha: 0.10),
                      border: Border.all(
                        color: isDark
                            ? accent.primary.withValues(alpha: 0.30)
                            : accent.primary.withValues(alpha: 0.20),
                        width: 1,
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _navItem('fonts/home.png', 0),
                    _navItem('fonts/search.png', 1),
                    _navItem('fonts/category.png', 2),
                    _navItem('fonts/love.png', 3),
                    _navItem('fonts/user.png', 4),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(String icon, int index) {
    final isSelected = _selectedIndex == index;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = context.watch<ThemeProvider>().accent;

    return Expanded(
      child: GestureDetector(
        onTap: () => _onItemTapped(index),
        behavior: HitTestBehavior.translucent,
        child: Center(
          child: AnimatedScale(
            scale: isSelected ? 1.12 : 1.0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutBack,
            child: Image.asset(
              icon,
              height: 22,
              width: 22,
              color: isSelected
                  ? accent.primary
                  : isDark
                      ? Colors.white.withValues(alpha: 0.40)
                      : Colors.black.withValues(alpha: 0.30),
              errorBuilder: (context, error, stackTrace) => Icon(
                _getFallbackIcon(index),
                size: 22,
                color: isSelected
                    ? accent.primary
                    : isDark
                        ? Colors.white.withValues(alpha: 0.40)
                        : Colors.black.withValues(alpha: 0.30),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
