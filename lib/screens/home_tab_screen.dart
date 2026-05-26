import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../models/popular_category.dart';
import '../services/auth_service.dart';
import '../services/user_profile_service.dart';
import '../services/popular_category_service.dart';
import '../services/product_service.dart';
import '../theme/app_theme.dart';
import 'home_subcategory_screen.dart';
import '../widgets/home/categories_section.dart';
import '../widgets/home/hero_section.dart';
import '../widgets/home/products_grid.dart';
import '../widgets/home/search_section.dart';
import '../widgets/transparent_cart_button.dart';
import '../widgets/transparent_currency_selector.dart';
import 'advanced_search_screen.dart';

/// Home feed matching the reference: blue header + search, categories, carousel, grid.
class HomeTabScreen extends StatefulWidget {
  final Animation<double> heroAnimation;
  final Animation<double> fadeAnimation;

  const HomeTabScreen({
    super.key,
    required this.heroAnimation,
    required this.fadeAnimation,
  });

  @override
  State<HomeTabScreen> createState() => _HomeTabScreenState();
}

class _HomeTabScreenState extends State<HomeTabScreen> {
  final ProductService _productService = ProductService();
  final PopularCategoryService _popularCategoryService = PopularCategoryService();
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All';

  DateTime _nowInSriLanka() {
    // Sri Lanka is UTC+5:30 (no DST).
    return DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
  }

  String _sriLankaGreeting() {
    final hour = _nowInSriLanka().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Stream<List<Product>> _getProductsStream() {
    final base = _selectedCategory == 'All'
        ? _productService.getProducts()
        : _productService.getProductsByCategory(_selectedCategory);
    return base.map(
      (list) => _productService.filterProducts(
        list,
        categoryTab: _selectedCategory,
        search: _searchController.text,
      ),
    );
  }

  void _openAdvancedSearch() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AdvancedSearchScreen(
          initialQuery: _searchController.text.trim(),
          initialCategory: _selectedCategory,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final profileSvc = Provider.of<UserProfileService>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = Theme.of(context).colorScheme.surface;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final username = (profileSvc.profile?.username ?? '').trim();
    final greetingName = username.isNotEmpty ? username : authService.userDisplayName;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.accentBlue,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 12, 18, 0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Good day for shopping',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.88),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_sriLankaGreeting()}, $greetingName',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.only(top: 2, right: 2),
                          child: TransparentCurrencySelector(),
                        ),
                        const TransparentCartButton(
                          iconColor: Colors.white,
                        ),
                      ],
                    ),
                  ),
                  SearchSection(
                    fadeAnimation: widget.fadeAnimation,
                    searchController: _searchController,
                    onChanged: (_) => setState(() {}),
                    onOpenAdvancedSearch: _openAdvancedSearch,
                    onSubmitted: _openAdvancedSearch,
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: ColoredBox(
            color: surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StreamBuilder<List<PopularCategory>>(
                  stream: _popularCategoryService.watchPopularCategories(),
                  builder: (context, snapshot) {
                    final categoryError = snapshot.error?.toString() ?? '';
                    final categoryPermissionDenied = categoryError.contains(
                      'permission-denied',
                    );
                    final dbCategories = snapshot.data ?? const <PopularCategory>[];
                    final categories = <Map<String, dynamic>>[
                      {
                        'name': 'All',
                        'icon': Icons.grid_view_rounded,
                        'imageUrl': '',
                      },
                      ...dbCategories.map(
                        (c) => {
                          'name': c.name,
                          'imageUrl': c.imageUrl,
                          'mediaUrl': c.mediaUrl,
                          'mediaType': c.mediaType,
                          'icon': Icons.category_outlined,
                        },
                      ),
                    ];

                    final availableNames = categories
                        .map((e) => (e['name'] ?? '').toString())
                        .toSet();
                    if (!availableNames.contains(_selectedCategory)) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!mounted) return;
                        setState(() => _selectedCategory = 'All');
                      });
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CategoriesSection(
                          fadeAnimation: widget.fadeAnimation,
                          categories: categories,
                          selectedCategory: _selectedCategory,
                          onCategorySelected: (category) {
                            setState(() {
                              _selectedCategory = category;
                            });
                            if (category != 'All') {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => HomeSubcategoryScreen(category: category),
                                ),
                              );
                            }
                          },
                        ),
                        if (categoryPermissionDenied)
                          Container(
                            margin: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF2A2A2A)
                                  : const Color(0xFFFFF3CD),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white12
                                    : const Color(0xFFFFE69C),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.warning_amber_rounded, size: 18),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Category data is blocked by Firestore rules.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
                HeroSection(heroAnimation: widget.heroAnimation),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Popular Products',
                        style: Theme.of(context).textTheme.headlineSmall?.apply(color: onSurface),
                      ),
                      TextButton(
                        onPressed: () {},
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'View all',
                          style: TextStyle(
                            color: AppColors.accentBlue,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        ProductsGrid(
          productsStream: _getProductsStream(),
          isDarkMode: isDark,
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 100)),
      ],
    );
  }
}
