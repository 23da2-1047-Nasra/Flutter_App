import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models/brand.dart';
import '../models/product.dart';
import '../models/subcategory.dart';
import '../screens/brand_detail_screen.dart';
import '../screens/subcategory_products_screen.dart';
import '../services/subcategory_service.dart';

class StoreCategorySection extends StatelessWidget {
  final String selectedCategory;
  final List<Brand> brands;
  final List<Product> scopedProducts;
  final bool isDark;

  const StoreCategorySection({
    super.key,
    required this.selectedCategory,
    required this.brands,
    required this.scopedProducts,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    String normKey(String value) => value
        .trim()
        .toLowerCase()
        .replaceAll('’', '\'')
        .replaceAll('‘', '\'')
        .replaceAll('\u00A0', ' ')
        .replaceAll(RegExp(r'\s+'), ' ');

    final subService = SubcategoryService();
    final subStream = selectedCategory == 'All'
        ? subService.watchAllEnabled()
        : subService.watchByParentCategory(selectedCategory);

    return SliverToBoxAdapter(
      child: StreamBuilder<List<Subcategory>>(
        stream: subStream,
        builder: (context, subSnap) {
          var subcategories = subSnap.data ?? const <Subcategory>[];
          if (selectedCategory == 'All') {
            final seen = <String, Subcategory>{};
            for (final sub in subcategories) {
              final key = normKey(sub.name);
              final existing = seen[key];
              if (existing == null || sub.order < existing.order) {
                seen[key] = sub;
              }
            }
            subcategories = seen.values.toList()
              ..sort((a, b) => a.order.compareTo(b.order));
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Text(
                  'Subcategories',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ),
              if (subcategories.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                  child: Text(
                    'No subcategories available for $selectedCategory yet.',
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.black54,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: subcategories.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.75,
                    ),
                    itemBuilder: (context, index) {
                      final sub = subcategories[index];
                      final count = scopedProducts
                          .where(
                            (p) =>
                                normKey(p.subcategory) == normKey(sub.name),
                          )
                          .length;
                      return _LogoCountCard(
                        logoUrl: sub.logoUrl,
                        title: sub.name,
                        count: count,
                        isDark: isDark,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => SubcategoryProductsScreen(
                                category: selectedCategory == 'All'
                                    ? sub.parentCategory
                                    : selectedCategory,
                                subcategory: sub.name,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text(
                  'Brands',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ),
              if (brands.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                  child: Text(
                    'No brands for $selectedCategory yet.',
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.black54,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: brands.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 2.55,
                    ),
                    itemBuilder: (context, index) {
                      final brand = brands[index];
                      final count = scopedProducts
                          .where((p) => p.brandId == brand.id)
                          .length;
                      return _LogoCountCard(
                        logoUrl: brand.logoUrl,
                        title: brand.name,
                        count: count > 0 ? count : brand.productCount,
                        isDark: isDark,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => BrandDetailScreen(brand: brand),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              const SizedBox(height: 8),
            ],
          );
        },
      ),
    );
  }
}

class _LogoCountCard extends StatelessWidget {
  final String logoUrl;
  final String title;
  final int count;
  final bool isDark;
  final VoidCallback? onTap;

  const _LogoCountCard({
    required this.logoUrl,
    required this.title,
    required this.count,
    required this.isDark,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final stroke = isDark ? Colors.white12 : const Color(0x1A111827);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: stroke),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 28,
                height: 28,
                child: logoUrl.trim().isEmpty
                    ? const Icon(Icons.storefront, color: Colors.white70)
                    : CachedNetworkImage(
                        imageUrl: logoUrl,
                        fit: BoxFit.contain,
                        errorWidget: (context, url, error) =>
                            const Icon(Icons.storefront, color: Colors.white70),
                      ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF111827),
                                fontWeight: FontWeight.w700,
                                fontSize: 12.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Color(0xFF3B82F6),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$count products',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.black54,
                          fontSize: 10.2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
