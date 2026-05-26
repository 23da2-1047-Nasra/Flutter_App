import 'package:flutter/material.dart';

import '../services/product_service.dart';
import '../theme/app_theme.dart';
import '../widgets/home/products_grid.dart';

/// Products for a subcategory — same card design as Popular Products on Home.
class SubcategoryProductsScreen extends StatelessWidget {
  final String category;
  final String subcategory;

  const SubcategoryProductsScreen({
    super.key,
    required this.category,
    required this.subcategory,
  });

  @override
  Widget build(BuildContext context) {
    final productService = ProductService();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : const Color(0xFFF7F7F8);

    return Scaffold(
      backgroundColor: bg,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            elevation: 0,
            backgroundColor: bg,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: isDark ? Colors.white : const Color(0xFF111111),
                size: 20,
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Text(
              subcategory,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                letterSpacing: -0.3,
                color: isDark ? Colors.white : const Color(0xFF111111),
              ),
            ),
            centerTitle: true,
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Text(
                category,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppColors.darkSecondaryText
                      : AppColors.lightSecondaryText,
                ),
              ),
            ),
          ),
          ProductsGrid(
            productsStream: productService.getProductsBySubcategory(
              category: category,
              subcategory: subcategory,
            ),
            isDarkMode: isDark,
            bottomPadding: 32,
          ),
        ],
      ),
    );
  }
}
