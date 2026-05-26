import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/cart_item.dart';
import '../../models/product.dart';
import '../../screens/fashion_product_detail_screen.dart';
import '../../services/auth_service.dart';
import '../../services/cart_service.dart';
import '../../services/currency_service.dart';
import '../../services/wishlist_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import '../../utils/image_url_utils.dart';
import '../skeleton_loading.dart';

/// Product grid styled like the reference cards (yellow %, heart, brand + verified, range, +).
class ProductsGrid extends StatefulWidget {
  final Stream<List<Product>> productsStream;
  final bool isDarkMode;
  /// Extra space below the grid (e.g. home tab needs room above bottom nav).
  final double bottomPadding;

  const ProductsGrid({
    super.key,
    required this.productsStream,
    this.isDarkMode = false,
    this.bottomPadding = 100,
  });

  @override
  State<ProductsGrid> createState() => _ProductsGridState();
}

class _ProductsGridState extends State<ProductsGrid> {
  String? _precacheSignature;

  Future<void> _precacheVisibleImages(
    BuildContext context,
    List<Product> products,
    int cacheWidthPx,
  ) async {
    final n = products.length < 24 ? products.length : 24;
    for (var i = 0; i < n; i++) {
      if (!mounted) return;
      final url = normalizeImageUrl(products[i].imageUrl);
      if (!isPrecacheableImageUrl(url)) continue;
      try {
        await precacheImage(
          CachedNetworkImageProvider(
            url,
            maxWidth: cacheWidthPx > 0 ? cacheWidthPx : 720,
          ),
          context,
        );
      } catch (_) {
        // Skip broken or blocked remote images (common on web/CORS).
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final horizontalPadding = 16.0;
    final crossAxisSpacing = 10.0;
    final cardWidth =
        ((size.width - (horizontalPadding * 2) - crossAxisSpacing) / 2)
            .clamp(120.0, 320.0);
    final imageCacheWidth = (cardWidth * dpr).round();

    return StreamBuilder<List<Product>>(
      stream: widget.productsStream,
      builder: (context, snapshot) {
        final showInitialLoading = snapshot.connectionState ==
                ConnectionState.waiting &&
            !snapshot.hasData;
        if (showInitialLoading) {
          return SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, widget.bottomPadding),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.78,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  return const SkeletonLoading(
                    isLoading: true,
                    child: ProductCardSkeleton(),
                  );
                },
                childCount: 6,
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          final err = snapshot.error.toString();
          final isPermissionIssue = err.contains('permission-denied');
          return SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 56,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isPermissionIssue
                          ? 'Cannot load products'
                          : 'Something went wrong',
                      style: TextStyle(
                        color: Colors.grey[700],
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isPermissionIssue
                          ? 'Firestore denied access. Update database rules, then refresh.'
                          : 'Please refresh and try again.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 56,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No products found',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Try another category or search',
                    style: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final products = snapshot.data!;
        final sig =
            '${products.length}:${products.take(12).map((p) => p.id).join('|')}';
        if (_precacheSignature != sig) {
          _precacheSignature = sig;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _precacheVisibleImages(context, products, imageCacheWidth);
          });
        }

        return SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, widget.bottomPadding),
          sliver: SliverGrid(
            // Use childAspectRatio (same as the loading/skeleton state) to keep
            // card heights consistent across screen sizes and avoid tiny
            // bottom overflows from rounding.
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.78,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final product = products[index];
                return ProductCard(
                  product: product,
                  index: index,
                  isDarkMode: widget.isDarkMode,
                  imageCacheWidth: imageCacheWidth,
                );
              },
              childCount: products.length,
            ),
          ),
        );
      },
    );
  }
}

class ProductCard extends StatefulWidget {
  final Product product;
  final int index;
  final bool isDarkMode;
  final int imageCacheWidth;

  const ProductCard({
    super.key,
    required this.product,
    required this.index,
    this.isDarkMode = false,
    this.imageCacheWidth = 0,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  int _discountPercent() {
    final h = widget.product.id.hashCode.abs();
    return 15 + (h % 65);
  }

  String _brandLabel() {
    final b = widget.product.brandName.trim();
    if (b.isNotEmpty) return b;
    return widget.product.category;
  }

  @override
  Widget build(BuildContext context) {
    final inWishlist = context.select<WishlistService, bool>(
      (w) => w.isWishlisted(widget.product.id),
    );
    final isSignedIn = context.select<AuthService, bool>(
      (a) => a.user != null,
    );
    final currency = context.watch<CurrencyService>();

    final cardBg = widget.isDarkMode ? AppColors.darkSurface : Colors.white;
    final cardBorder = widget.isDarkMode ? Colors.white12 : const Color(0xFFEAECEF);
    final titleColor = widget.isDarkMode ? Colors.white : const Color(0xFF111827);
    final subtle = widget.isDarkMode ? AppColors.darkSecondaryText : const Color(0xFF6B7280);

    void openDetail() {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) =>
              FashionProductDetailScreen(product: widget.product),
        ),
      );
    }

    return RepaintBoundary(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        child: Container(
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: cardBorder,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: widget.isDarkMode ? 0.22 : 0.04,
                ),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 10,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Material(
                    color: widget.isDarkMode ? const Color(0xFF2C2C2E) : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: openDetail,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: CachedNetworkImage(
                              imageUrl: widget.product.imageUrl.trim().isEmpty
                                  ? Constants.defaultProductImage
                                  : widget.product.imageUrl,
                              fit: BoxFit.cover,
                              memCacheWidth: widget.imageCacheWidth > 0 ? widget.imageCacheWidth : null,
                              memCacheHeight: widget.imageCacheWidth > 0
                                  ? (widget.imageCacheWidth * 1.1).round()
                                  : null,
                              maxWidthDiskCache: widget.imageCacheWidth > 0
                                  ? (widget.imageCacheWidth * 2).clamp(400, 1600).round()
                                  : 1200,
                              maxHeightDiskCache: widget.imageCacheWidth > 0
                                  ? (widget.imageCacheWidth * 2.4).clamp(400, 1800).round()
                                  : 1400,
                              fadeInDuration: Duration.zero,
                              fadeOutDuration: Duration.zero,
                              filterQuality: FilterQuality.low,
                              placeholder: (context, url) => const Center(
                                child: SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              ),
                              errorWidget: (context, url, error) => Center(
                                child: Icon(
                                  Icons.image_not_supported,
                                  color: Colors.grey,
                                  size: 38,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 10,
                            left: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.discountYellow.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${_discountPercent()}%',
                                style: const TextStyle(
                                  color: Color(0xFF1A1A1A),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 6,
                            right: 6,
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () {
                                  if (!isSignedIn) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Sign in to save to wishlist')),
                                    );
                                    return;
                                  }
                                  context.read<WishlistService>().toggle(widget.product.id);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(6),
                                  child: Icon(
                                    inWishlist ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                    color: inWishlist ? const Color(0xFFFF5C5C) : const Color(0xFF9CA3AF),
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 7,
                child: Padding(
                  // Slightly smaller bottom padding to prevent fixed-card
                  // rounding from causing tiny RenderFlex overflows.
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    // Keep the layout deterministic for fixed grid cells.
                    // Using an Expanded title section prevents bottom overflows.
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Expanded(
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: openDetail,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.product.name,
                                  style: TextStyle(
                                    fontSize: 12.8,
                                    fontWeight: FontWeight.w800,
                                    color: titleColor,
                                    height: 1.15,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _brandLabel(),
                                        style: TextStyle(
                                          fontSize: 10.8,
                                          fontWeight: FontWeight.w600,
                                          color: subtle,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(Icons.verified_rounded,
                                        color: AppColors.accentBlue, size: 16),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(left: 2),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: openDetail,
                                  child: Text(
                                    currency.formatRangeUsd(
                                      widget.product.price * 0.78,
                                      widget.product.price * 1.18,
                                    ),
                                    style: TextStyle(
                                      fontSize: 13.0,
                                      fontWeight: FontWeight.w800,
                                      color: titleColor,
                                      letterSpacing: -0.2,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Material(
                            color: AppColors.accentBlue,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              onTap: () {
                                if (!isSignedIn) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Sign in to add items to your bag')),
                                  );
                                  return;
                                }
                                context.read<CartService>().addToCart(
                                      CartItem(
                                        productId: widget.product.id,
                                        name: widget.product.name,
                                        price: widget.product.price,
                                        imageUrl: widget.product.imageUrl.isNotEmpty
                                            ? widget.product.imageUrl
                                            : Constants.defaultProductImage,
                                        quantity: 1,
                                        category: widget.product.category,
                                      ),
                                    );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('${widget.product.name} added to bag'),
                                    behavior: SnackBarBehavior.floating,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(14),
                              child: const SizedBox(
                                width: 42,
                                height: 42,
                                child: Icon(Icons.add, color: Colors.white, size: 22),
                              ),
                            ),
                          ),
                        ],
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
