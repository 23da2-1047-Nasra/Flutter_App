import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/cart_item.dart';
import '../models/product.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';
import '../services/wishlist_service.dart';

class FashionProductDetailScreen extends StatefulWidget {
  const FashionProductDetailScreen({super.key, required this.product});
  final Product product;

  @override
  State<FashionProductDetailScreen> createState() =>
      _FashionProductDetailScreenState();
}

class _FashionProductDetailScreenState extends State<FashionProductDetailScreen> {
  late final PageController _pageController;
  int _imageIndex = 0;
  int _quantity = 1;
  int _colorIndex = 0;
  int _sizeIndex = 1;

  static const _ink = Color(0xFF111827);
  static const _accent = Color(0xFF2563EB);
  static const _saleBg = Color(0xFFFDE68A);
  static const _colors = [Color(0xFF111827), Color(0xFFB45309), Color(0xFF2563EB)];
  static const _sizes = ['S', 'M', 'L', 'XL'];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<String> get _images {
    final list = <String>[
      widget.product.imageUrl.trim(),
      ...widget.product.subImageUrls.map((e) => e.trim()),
    ].where((e) => e.isNotEmpty).toSet().toList();
    return list.isEmpty ? const [''] : list;
  }

  bool get _inStock => widget.product.stock > 0;
  int get _discount => 10 + (widget.product.id.hashCode.abs() % 35);
  int get _reviews => 120 + (widget.product.id.hashCode.abs() % 130);

  double get _currentPrice {
    var p = widget.product.price;
    if (_sizeIndex == 2) p += 1.5;
    if (_sizeIndex == 3) p += 3.0;
    return p;
  }

  Future<void> _share() async {
    await Clipboard.setData(
      ClipboardData(text: '${widget.product.name} - \$${_currentPrice.toStringAsFixed(2)}'),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Product details copied')),
    );
  }

  Future<void> _addToCart() async {
    if (!_inStock) return;
    final cart = context.read<CartService>();
    await cart.addToCart(
      CartItem(
        productId: widget.product.id,
        name: widget.product.name,
        price: _currentPrice,
        imageUrl: widget.product.imageUrl,
        quantity: _quantity,
        category: widget.product.category,
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$_quantity x ${widget.product.name} added to cart'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final wish = context.watch<WishlistService>();
    final isFav = wish.isWishlisted(widget.product.id);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      bottomNavigationBar: _BottomBar(
        quantity: _quantity,
        canAdd: _inStock,
        onMinus: () => setState(() => _quantity = _quantity > 1 ? _quantity - 1 : 1),
        onPlus: () => setState(() => _quantity++),
        onAdd: _addToCart,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 410,
              child: Stack(
                children: [
                  Container(color: Colors.white),
                  PageView.builder(
                    controller: _pageController,
                    itemCount: _images.length,
                    onPageChanged: (i) => setState(() => _imageIndex = i),
                    itemBuilder: (_, i) => Padding(
                      padding: const EdgeInsets.fromLTRB(18, 62, 18, 34),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: _NetImage(url: _images[i]),
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          _RoundAction(
                            icon: Icons.arrow_back_ios_new_rounded,
                            onTap: () => Navigator.pop(context),
                          ),
                          const Spacer(),
                          _RoundAction(
                            icon: isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            iconColor: isFav ? const Color(0xFFEF4444) : _ink,
                            onTap: () {
                              if (auth.user == null) return;
                              context.read<WishlistService>().toggle(widget.product.id);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    left: 18,
                    bottom: 10,
                    child: SizedBox(
                      height: 72,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _images.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (_, i) {
                          final selected = _imageIndex == i;
                          return GestureDetector(
                            onTap: () {
                              setState(() => _imageIndex = i);
                              _pageController.animateToPage(
                                i,
                                duration: const Duration(milliseconds: 240),
                                curve: Curves.easeOut,
                              );
                            },
                            child: Container(
                              width: 68,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected ? _accent : const Color(0xFFE5E7EB),
                                  width: selected ? 2 : 1,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: _NetImage(url: _images[i]),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Colors.amber, size: 22),
                      const SizedBox(width: 4),
                      Text('5.0 ($_reviews)', style: const TextStyle(fontWeight: FontWeight.w600)),
                      const Spacer(),
                      IconButton(onPressed: _share, icon: const Icon(Icons.ios_share_rounded)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _saleBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('$_discount%', style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '\$${_currentPrice.toStringAsFixed(2)}',
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: _ink),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(widget.product.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(
                    'Status: ${_inStock ? 'In Stock' : 'Out of Stock'}',
                    style: TextStyle(
                      color: _inStock ? const Color(0xFF059669) : const Color(0xFFDC2626),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const CircleAvatar(radius: 14, child: Icon(Icons.storefront_outlined, size: 16)),
                      const SizedBox(width: 8),
                      Text(
                        widget.product.category.isEmpty ? 'Brand' : widget.product.category,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.verified_rounded, color: _accent, size: 18),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Variation: Price \$${_currentPrice.toStringAsFixed(2)}  |  Stock ${_inStock ? 'Available' : 'Not available'}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text('Color', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Row(
                    children: List.generate(_colors.length, (i) {
                      final selected = i == _colorIndex;
                      return GestureDetector(
                        onTap: () => setState(() => _colorIndex = i),
                        child: Container(
                          margin: const EdgeInsets.only(right: 12),
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _colors[i],
                            shape: BoxShape.circle,
                            border: selected ? Border.all(color: _accent, width: 2.5) : null,
                          ),
                          child: selected ? const Icon(Icons.check, size: 18, color: Colors.white) : null,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 18),
                  const Text('Size', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: List.generate(_sizes.length, (i) {
                      final selected = i == _sizeIndex;
                      return ChoiceChip(
                        selected: selected,
                        label: Text(_sizes[i]),
                        onSelected: (_) => setState(() => _sizeIndex = i),
                      );
                    }),
                  ),
                  const SizedBox(height: 18),
                  const Text('Description', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(
                    widget.product.description,
                    style: const TextStyle(height: 1.5, color: Color(0xFF4B5563)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NetImage extends StatelessWidget {
  const _NetImage({required this.url});
  final String url;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return Container(color: const Color(0xFFF3F4F6), child: const Icon(Icons.image_not_supported_outlined));
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      placeholder: (_, __) => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      errorWidget: (_, __, ___) => const Icon(Icons.broken_image_outlined),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({required this.icon, required this.onTap, this.iconColor});
  final IconData icon;
  final VoidCallback onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, color: iconColor ?? _FashionProductDetailScreenState._ink),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.quantity,
    required this.canAdd,
    required this.onMinus,
    required this.onPlus,
    required this.onAdd,
  });

  final int quantity;
  final bool canAdd;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 12,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    IconButton(onPressed: onMinus, icon: const Icon(Icons.remove_rounded)),
                    SizedBox(
                      width: 30,
                      child: Text('$quantity', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    IconButton(onPressed: onPlus, icon: const Icon(Icons.add_rounded)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: canAdd ? onAdd : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Add to Cart', style: TextStyle(fontWeight: FontWeight.w700)),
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
