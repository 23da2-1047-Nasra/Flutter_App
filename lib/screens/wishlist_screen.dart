import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../services/currency_service.dart';
import '../services/wishlist_service.dart';
import '../theme/app_theme.dart';
import 'fashion_product_detail_screen.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  bool _listExpanded = true;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final wish = context.watch<WishlistService>();
    final currency = context.watch<CurrencyService>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ColoredBox(
        color: isDark ? AppColors.darkBackground : AppColors.lightBackground,
        child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Text(
                'Wishlist',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : Colors.black,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<List<Product>>(
                initialData: const <Product>[],
                stream: wish.wishlistProductsStream(),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Could not load wishlist.\n${snap.error}',
                          style: TextStyle(
                            color: isDark
                                ? AppColors.darkSecondaryText
                                : AppColors.lightSecondaryText,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  final showInitialLoading = snap.connectionState ==
                          ConnectionState.waiting &&
                      !snap.hasData;
                  if (showInitialLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final list = snap.data ?? const <Product>[];
                  if (list.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.favorite_border_rounded,
                            size: 56,
                            color: isDark
                                ? Colors.white24
                                : Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No saved items yet',
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.darkSecondaryText
                                  : AppColors.lightSecondaryText,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final muted = isDark
                      ? AppColors.darkSecondaryText
                      : AppColors.lightSecondaryText;

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                    children: [
                      Card(
                        color: isDark ? AppColors.darkSurface : Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: isDark
                                ? Colors.white12
                                : const Color(0xFFE5E5E5),
                          ),
                        ),
                        child: ExpansionTile(
                          key: PageStorageKey<int>(list.length),
                          initiallyExpanded: _listExpanded,
                          onExpansionChanged: (v) =>
                              setState(() => _listExpanded = v),
                          tilePadding:
                              const EdgeInsets.symmetric(horizontal: 12),
                          childrenPadding: const EdgeInsets.only(bottom: 8),
                          title: Text(
                            'Saved products',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          subtitle: Text(
                            '${list.length} item${list.length == 1 ? '' : 's'} · tap to expand or collapse',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: muted,
                              height: 1.3,
                            ),
                          ),
                          children: [
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: list.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, i) {
                                final p = list[i];
                                return _WishlistListRow(
                                  product: p,
                                  isDark: isDark,
                                  priceLabel: currency.format(p.price),
                                  onOpen: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            FashionProductDetailScreen(
                                          product: p,
                                        ),
                                      ),
                                    );
                                  },
                                  onRemove: () => wish.remove(p.id),
                                );
                              },
                            ),
                          ],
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
    );
  }
}

class _WishlistListRow extends StatelessWidget {
  final Product product;
  final bool isDark;
  final String priceLabel;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  const _WishlistListRow({
    required this.product,
    required this.isDark,
    required this.priceLabel,
    required this.onOpen,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final border = isDark ? Colors.white12 : const Color(0xFFE5E5E5);
    final url = product.imageUrl.trim();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: url.isEmpty
                      ? ColoredBox(
                          color: isDark
                              ? Colors.white10
                              : Colors.grey.shade200,
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            color: isDark ? Colors.white24 : Colors.grey,
                          ),
                        )
                      : CachedNetworkImage(
                          imageUrl: url,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => ColoredBox(
                            color: isDark
                                ? Colors.white10
                                : Colors.grey.shade200,
                          ),
                          errorWidget: (context, url, error) => ColoredBox(
                            color: isDark
                                ? Colors.white10
                                : Colors.grey.shade200,
                            child: const Icon(Icons.broken_image_outlined),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        height: 1.25,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    if (product.brandName.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        product.brandName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: isDark
                              ? AppColors.darkSecondaryText
                              : AppColors.lightSecondaryText,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      priceLabel,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppColors.accentBlue,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Remove from wishlist',
                onPressed: onRemove,
                icon: Icon(
                  Icons.favorite,
                  color: isDark ? Colors.redAccent.shade100 : Colors.redAccent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
