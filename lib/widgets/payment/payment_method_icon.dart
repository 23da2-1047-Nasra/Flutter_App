import 'package:flutter/material.dart';

import '../../constants/payment_assets.dart';
import '../../theme/app_theme.dart';

/// Brand image for Visa, MasterCard, or Cash on Delivery.
class PaymentMethodIcon extends StatelessWidget {
  final String paymentMethod;
  final double width;
  final double height;

  const PaymentMethodIcon({
    super.key,
    required this.paymentMethod,
    this.width = 44,
    this.height = 28,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = isDark ? Colors.white12 : const Color(0xFFE5E5E5);

    return Container(
      width: width + 16,
      height: height + 14,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2C2C2E) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      alignment: Alignment.center,
      child: Image.asset(
        PaymentAssets.forMethod(paymentMethod),
        width: width,
        height: height,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (context, error, stackTrace) {
          return Icon(
            _fallbackIcon(paymentMethod),
            size: 22,
            color: _fallbackColor(paymentMethod),
          );
        },
      ),
    );
  }

  IconData _fallbackIcon(String method) {
    switch (method) {
      case 'visa':
      case 'mastercard':
        return Icons.credit_card_rounded;
      default:
        return Icons.payments_rounded;
    }
  }

  Color _fallbackColor(String method) {
    switch (method) {
      case 'visa':
        return const Color(0xFF2563EB);
      case 'mastercard':
        return const Color(0xFFEF4444);
      default:
        return AppColors.accentBlue;
    }
  }
}
