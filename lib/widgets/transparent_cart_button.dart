import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/cart_service.dart';
import 'transparent_count_badge.dart';

/// Cart icon with no background and a red outline count badge.
class TransparentCartButton extends StatelessWidget {
  final Color iconColor;
  final double iconSize;
  final EdgeInsets padding;

  const TransparentCartButton({
    super.key,
    required this.iconColor,
    this.iconSize = 28,
    this.padding = const EdgeInsets.all(8),
  });

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartService>();

    return IconButton(
      onPressed: () => Navigator.of(context).pushNamed('/cart'),
      padding: padding,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      style: IconButton.styleFrom(
        backgroundColor: Colors.transparent,
        foregroundColor: iconColor,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        overlayColor: iconColor.withValues(alpha: 0.1),
      ),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(Icons.shopping_bag_outlined, size: iconSize),
          if (cart.itemCount > 0)
            Positioned(
              right: -2,
              top: -5,
              child: TransparentCountBadge(
                count: cart.itemCount,
                fontSize: 9,
              ),
            ),
        ],
      ),
    );
  }
}
