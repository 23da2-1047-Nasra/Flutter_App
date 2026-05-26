import 'package:flutter/material.dart';

/// Outline count badge — matches wishlist style on the bottom nav.
class TransparentCountBadge extends StatelessWidget {
  final int count;
  final double fontSize;

  static const Color badgeRed = Color(0xFFEF4444);

  const TransparentCountBadge({
    super.key,
    required this.count,
    this.fontSize = 8,
  });

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      constraints: const BoxConstraints(minWidth: 15, minHeight: 15),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: badgeRed, width: 1.3),
      ),
      alignment: Alignment.center,
      child: Text(
        count > 9 ? '9+' : '$count',
        style: TextStyle(
          color: badgeRed,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    );
  }
}
