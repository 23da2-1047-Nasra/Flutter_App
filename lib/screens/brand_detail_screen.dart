import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/brand.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import '../services/cart_service.dart';
import '../services/product_service.dart';
import '../services/wishlist_service.dart';
import '../theme/app_theme.dart';
import 'fashion_product_detail_screen.dart';
import '../widgets/home/products_grid.dart' as home_cards;

enum _BrandProductSort { name, priceLow, priceHigh }

/// Brand page: summary card, sortable product grid (Firestore), cart + wishlist actions.
class BrandDetailScreen extends StatefulWidget {
  final Brand brand;

  const BrandDetailScreen({super.key, required this.brand});

  @override
  State<BrandDetailScreen> createState() => _BrandDetailScreenState();
}

class _BrandDetailScreenState extends State<BrandDetailScreen> {
  final _productService = ProductService();
  _BrandProductSort _sort = _BrandProductSort.name;

  List<Product> _sorted(List<Product> raw) {
    final list = List<Product>.from(raw);
    switch (_sort) {
      case _BrandProductSort.name:
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;
      case _BrandProductSort.priceLow:
        list.sort((a, b) => a.price.compareTo(b.price));
        break;
      case _BrandProductSort.priceHigh:
        list.sort((a, b) => b.price.compareTo(a.price));
        break;
    }
    return list;
  }

  String get _sortLabel {
    switch (_sort) {
      case _BrandProductSort.name:
        return 'Name';
      case _BrandProductSort.priceLow:
        return 'Price: Low to high';
      case _BrandProductSort.priceHigh:
        return 'Price: High to low';
    }
  }

  Future<void> _pickSort() async {
    final choice = await showModalBottomSheet<_BrandProductSort>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                title: const Text('Name'),
                trailing: _sort == _BrandProductSort.name
                    ? const Icon(Icons.check, color: AppColors.accentBlue)
                    : null,
                onTap: () => Navigator.pop(ctx, _BrandProductSort.name),
              ),
              ListTile(
                title: const Text('Price: Low to high'),
                trailing: _sort == _BrandProductSort.priceLow
                    ? const Icon(Icons.check, color: AppColors.accentBlue)
                    : null,
                onTap: () => Navigator.pop(ctx, _BrandProductSort.priceLow),
              ),
              ListTile(
                title: const Text('Price: High to low'),
                trailing: _sort == _BrandProductSort.priceHigh
                    ? const Icon(Icons.check, color: AppColors.accentBlue)
                    : null,
                onTap: () => Navigator.pop(ctx, _BrandProductSort.priceHigh),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
    if (choice != null) setState(() => _sort = choice);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : const Color(0xFFF7F7F8);
    final primary = isDark ? Colors.white : const Color(0xFF111111);
    final secondary =
        isDark ? AppColors.darkSecondaryText : const Color(0xFF8E8E93);
    final card = isDark ? AppColors.darkSurface : Colors.white;
    final imageBg = isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7);
    final size = MediaQuery.sizeOf(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final horizontalPadding = 16.0;
    final crossAxisSpacing = 14.0;
    final cardWidth =
        ((size.width - (horizontalPadding * 2) - crossAxisSpacing) / 2)
            .clamp(120.0, 360.0);
    final imageCacheWidth = (cardWidth * dpr).round();

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.arrow_back_ios_new_rounded,
                          size: 20, color: primary),
                    ),
                  ),
                  Text(
                    'Brand',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.07),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: imageBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: widget.brand.logoUrl.isEmpty
                          ? Center(
                              child: Text(
                                widget.brand.name.isNotEmpty
                                    ? widget.brand.name[0].toUpperCase()
                                    : '?',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: primary,
                                ),
                              ),
                            )
                          : CachedNetworkImage(
                              imageUrl: widget.brand.logoUrl,
                              fit: BoxFit.contain,
                              errorWidget: (_, __, ___) => Center(
                                child: Text(
                                  widget.brand.name.isNotEmpty
                                      ? widget.brand.name[0].toUpperCase()
                                      : '?',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: primary,
                                  ),
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: StreamBuilder<List<Product>>(
                        stream: _productService.getProductsByBrandId(widget.brand.id),
                        builder: (context, snap) {
                          final n = snap.data?.length ?? widget.brand.productCount;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      widget.brand.name,
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: primary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (widget.brand.verified) ...[
                                    const SizedBox(width: 6),
                                    const Icon(Icons.verified_rounded,
                                        color: AppColors.accentBlue, size: 20),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '$n products',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                  color: secondary,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Text(
                'Products',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: primary,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Material(
                color: card,
                borderRadius: BorderRadius.circular(28),
                child: InkWell(
                  onTap: _pickSort,
                  borderRadius: BorderRadius.circular(28),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: isDark ? Colors.white12 : const Color(0xFFE5E5EA),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.tune_rounded, size: 22, color: secondary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _sortLabel,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: primary,
                            ),
                          ),
                        ),
                        Icon(Icons.keyboard_arrow_down_rounded,
                            color: secondary, size: 26),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<List<Product>>(
                stream: _productService.getProductsByBrandId(widget.brand.id),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Could not load products',
                          style: TextStyle(color: primary),
                        ),
                      ),
                    );
                  }
                  if (snap.connectionState == ConnectionState.waiting &&
                      !snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final list = _sorted(snap.data ?? []);
                  if (list.isEmpty) {
                    return Center(
                      child: Text(
                        'No products for this brand yet',
                        style: TextStyle(color: secondary, fontSize: 15),
                      ),
                    );
                  }
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      // Match the Popular Products / ProductsGrid card layout.
                      childAspectRatio: 0.78,
                    ),
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      // Reuse the exact same product card design used across the app
                      // (Popular Products box / ProductsGrid).
                      return home_cards.ProductCard(
                        product: list[index],
                        index: index,
                        isDarkMode: isDark,
                        imageCacheWidth: imageCacheWidth,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
