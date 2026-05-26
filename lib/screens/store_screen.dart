import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../models/brand.dart';
import '../models/popular_category.dart';
import '../models/product.dart';
import '../services/popular_category_service.dart';
import '../services/product_service.dart';
import '../services/store_data_service.dart';
import '../theme/app_theme.dart';
import '../widgets/home/products_grid.dart';
import '../widgets/transparent_cart_button.dart';
import 'fashion_product_detail_screen.dart';
import 'advanced_search_screen.dart';
import 'store_category_section.dart';

/// Store tab: search, category tabs, featured brands, highlights, recommendations.
class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  final _searchController = TextEditingController();
  final _productService = ProductService();
  final _storeData = StoreDataService();
  final _popularCategoryService = PopularCategoryService();
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _storeData.ensureSeedData();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final surface = isDark ? AppColors.darkSurface : Colors.white;
    final border = isDark ? Colors.white12 : const Color(0xFFE5E5E5);
    final size = MediaQuery.sizeOf(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final horizontalPadding = 16.0;
    final crossAxisSpacing = 10.0;
    final cardWidth =
        ((size.width - (horizontalPadding * 2) - crossAxisSpacing) / 2)
            .clamp(120.0, 320.0);
    final imageCacheWidth = (cardWidth * dpr).round();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ColoredBox(
        color: bg,
        child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 16, 4),
              child: Row(
                children: [
                  Text(
                    'Store',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : Colors.black,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const Spacer(),
                  TransparentCartButton(
                    iconColor: isDark ? Colors.white : Colors.black87,
                    iconSize: 26,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _openAdvancedSearch(),
                textInputAction: TextInputAction.search,
                style: TextStyle(color: isDark ? Colors.white : Colors.black),
                decoration: InputDecoration(
                  hintText: 'Search products, brands…',
                  hintStyle: TextStyle(
                    color: isDark ? Colors.white38 : Colors.black38,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: isDark ? Colors.white54 : Colors.black45,
                  ),
                  suffixIcon: IconButton(
                    tooltip: 'Advanced search',
                    onPressed: _openAdvancedSearch,
                    icon: Icon(
                      Icons.tune_rounded,
                      color: isDark ? Colors.white54 : Colors.black45,
                    ),
                  ),
                  filled: true,
                  fillColor: surface,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: border),
                  ),
                ),
              ),
            ),
            StreamBuilder<List<PopularCategory>>(
              stream: _popularCategoryService.watchPopularCategories(),
              builder: (context, snap) {
                final names = <String>['All'];
                final fromDb = snap.data ?? [];
                if (fromDb.isEmpty) {
                  names.addAll([
                    'Women',
                    'Men',
                    'Accessories',
                    'Footwear',
                    'Kids',
                  ]);
                } else {
                  for (final c in fromDb) {
                    final n = c.name.trim();
                    if (n.isNotEmpty) names.add(n);
                  }
                }
                return SizedBox(
                  height: 44,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: names.length,
                    itemBuilder: (context, i) {
                      final label = names[i];
                      final sel = _selectedCategory == label;
                      return Padding(
                        padding: const EdgeInsets.only(right: 20),
                        child: InkWell(
                          onTap: () =>
                              setState(() => _selectedCategory = label),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                label,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                  color: sel
                                      ? AppColors.accentBlue
                                      : (isDark
                                          ? AppColors.darkSecondaryText
                                          : AppColors.lightSecondaryText),
                                ),
                              ),
                              Container(
                                height: 2,
                                width: 36,
                                decoration: BoxDecoration(
                                  color: sel
                                      ? AppColors.accentBlue
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<List<Product>>(
                stream: _productService.getProducts(),
                builder: (context, prodSnap) {
                  if (prodSnap.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.cloud_off_outlined,
                              size: 48,
                              color: isDark ? Colors.white38 : Colors.black38,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Could not load products',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white : Colors.black,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${prodSnap.error}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark
                                    ? AppColors.darkSecondaryText
                                    : AppColors.lightSecondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  if (prodSnap.connectionState == ConnectionState.waiting &&
                      !prodSnap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final all = prodSnap.data ?? [];
                  final scoped = _productService.filterProducts(
                    all,
                    categoryTab: _selectedCategory,
                    search: _searchController.text,
                  );

                  return StreamBuilder<List<Brand>>(
                    stream: _storeData.brandsStream(),
                    builder: (context, brandSnap) {
                      final brands = brandSnap.data ?? [];
                      final brandsForSelected = _storeData.brandsForStoreTab(
                        brands,
                        _selectedCategory,
                      );

                      // Used for highlight blocks below.
                      final featured = brandsForSelected.where((b) => b.featured).toList();

                      return CustomScrollView(
                        slivers: [
                          StoreCategorySection(
                            selectedCategory: _selectedCategory,
                            brands: brandsForSelected,
                            scopedProducts: scoped,
                            isDark: isDark,
                          ),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 20, 12, 8),
                              child: Text(
                                'Top picks by brand',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? Colors.white : Colors.black,
                                ),
                              ),
                            ),
                          ),
                          SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final highlights = featured.take(3).toList();
                                final b = highlights[index];
                                return Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                      16, 0, 16, 16),
                                  child: _BrandHighlightCard(
                                    brand: b,
                                    productService: _productService,
                                    isDark: isDark,
                                  ),
                                );
                              },
                              childCount: featured.length >= 3
                                  ? 3
                                  : featured.length,
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                              child: Text(
                                'You might like',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? Colors.white : Colors.black,
                                ),
                              ),
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: StreamBuilder<List<Product>>(
                              stream: _productService.getRecommendedProducts(),
                              builder: (context, recSnap) {
                                final rec = recSnap.data ?? [];
                                final recScoped = _productService.filterProducts(
                                  rec,
                                  categoryTab: _selectedCategory,
                                  search: _searchController.text,
                                );
                                final fallback = List<Product>.from(scoped)
                                  ..sort(
                                    (a, b) =>
                                        b.createdAt.compareTo(a.createdAt),
                                  );
                                final display = recScoped.isNotEmpty
                                    ? recScoped.take(12).toList()
                                    : fallback.take(12).toList();
                                if (display.isEmpty) {
                                  return Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        24, 0, 24, 120),
                                    child: SizedBox(
                                      height: 120,
                                      child: Center(
                                        child: Text(
                                          _searchController.text.trim().isEmpty
                                              ? 'No items in this category yet'
                                              : 'No matches for your search',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: isDark
                                                ? AppColors.darkSecondaryText
                                                : AppColors.lightSecondaryText,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }
                                return Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 0, 16, 120),
                                  child: GridView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: display.length,
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      crossAxisSpacing: 10,
                                      mainAxisSpacing: 10,
                                      childAspectRatio: 0.78,
                                    ),
                                    itemBuilder: (context, i) {
                                      return ProductCard(
                                        product: display[i],
                                        index: i,
                                        isDarkMode: isDark,
                                        imageCacheWidth: imageCacheWidth,
                                      );
                                    },
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _BrandHighlightCard extends StatelessWidget {
  final Brand brand;
  final ProductService productService;
  final bool isDark;

  const _BrandHighlightCard({
    required this.brand,
    required this.productService,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE5E5E5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                if (brand.logoUrl.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: brand.logoUrl,
                    width: 40,
                    height: 40,
                    fit: BoxFit.contain,
                  )
                else
                  const SizedBox(width: 40, height: 40),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    brand.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                ),
                if (brand.verified)
                  const Icon(Icons.verified_rounded,
                      color: AppColors.accentBlue),
              ],
            ),
          ),
          StreamBuilder<List<Product>>(
            stream: productService.getProductsByBrandId(brand.id, limit: 3),
            builder: (context, snap) {
              final list = snap.data ?? [];
              return Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                child: Row(
                  children: List.generate(3, (i) {
                    if (i >= list.length) {
                      return Expanded(
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: Container(
                            margin: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white10 : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(Icons.image_outlined,
                                color: Colors.grey.shade400),
                          ),
                        ),
                      );
                    }
                    final p = list[i];
                    return Expanded(
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        FashionProductDetailScreen(product: p),
                                  ),
                                );
                              },
                              child: CachedNetworkImage(
                                imageUrl: p.imageUrl,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => Container(
                                  color: isDark
                                      ? Colors.white10
                                      : Colors.grey.shade200,
                                ),
                                errorWidget: (context, url, error) => Container(
                                  color: isDark
                                      ? Colors.white10
                                      : Colors.grey.shade200,
                                  child: Icon(
                                    Icons.image_not_supported_outlined,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _YouMightLikeCard extends StatelessWidget {
  final Product product;
  final int index;
  final bool isDark;

  const _YouMightLikeCard({
    required this.product,
    required this.index,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final discount = product.effectiveDiscountPercent;
    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE5E5E5),
        ),
      ),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => FashionProductDetailScreen(product: product),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(15)),
                    child: SizedBox(
                      width: double.infinity,
                      child: CachedNetworkImage(
                        imageUrl: product.imageUrl,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: isDark
                              ? Colors.white10
                              : Colors.grey.shade200,
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: isDark
                              ? Colors.white10
                              : Colors.grey.shade200,
                          child: Icon(
                            Icons.checkroom_outlined,
                            color: Colors.grey.shade500,
                            size: 40,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (discount > 0)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD93D),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$discount%',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

