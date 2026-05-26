import 'package:flutter/material.dart';

/// Red outline count badge — matches wishlist nav styling.
class CountOutlineBadge extends StatelessWidget {
  final int count;
  final double fontSize;
  final EdgeInsets padding;
  final BoxConstraints constraints;

  static const Color badgeRed = Color(0xFFEF4444);

  const CountOutlineBadge({
    super.key,
    required this.count,
    this.fontSize = 8,
    this.padding = const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
    this.constraints = const BoxConstraints(minWidth: 15, minHeight: 15),
  });

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();

    return Container(
      padding: padding,
      constraints: constraints,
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
