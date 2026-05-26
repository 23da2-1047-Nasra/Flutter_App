import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/cart_item.dart';
import '../models/order.dart';
import '../theme/app_theme.dart';

class OrderDetailScreen extends StatelessWidget {
  final Order order;

  const OrderDetailScreen({super.key, required this.order});

  static String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
      case 'processing':
        return 'Processing';
      case 'shipped':
        return 'Shipment on the way';
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : const Color(0xFFF2F2F7);
    final primary = isDark ? Colors.white : Colors.black87;
    final df = DateFormat('dd MMM yyyy');

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.darkBackground : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: primary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Order ${order.displayOrderId}',
          style: TextStyle(
            color: primary,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          _infoCard(
            isDark,
            children: [
              _row('Status', _statusLabel(order.status), primary, isDark,
                  valueColor: const Color(0xFF5B4FD9)),
              _divider(isDark),
              _row('Status date', df.format(order.statusDate), primary, isDark),
              _divider(isDark),
              _row('Shipping date',
                  df.format(order.shippingDate ?? order.createdAt.add(const Duration(days: 7))),
                  primary, isDark),
              _divider(isDark),
              _row('Order ID', order.displayOrderId, primary, isDark),
              _divider(isDark),
              _row('Placed', df.format(order.createdAt), primary, isDark),
              _divider(isDark),
              _row('Payment', order.paymentMethod, primary, isDark),
              if (order.subtotal > 0 && order.subtotal != order.totalAmount) ...[
                _divider(isDark),
                _row('Subtotal', '\$${order.subtotal.toStringAsFixed(2)}', primary, isDark),
              ],
              if (order.shippingFee > 0) ...[
                _divider(isDark),
                _row('Shipping', '\$${order.shippingFee.toStringAsFixed(2)}', primary, isDark),
              ],
              if (order.taxAmount > 0) ...[
                _divider(isDark),
                _row('Tax', '\$${order.taxAmount.toStringAsFixed(2)}', primary, isDark),
              ],
              _divider(isDark),
              _row('Total', '\$${order.totalAmount.toStringAsFixed(2)}', primary, isDark,
                  valueBold: true),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Shipping address',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            order.shippingAddress,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Items',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: primary,
            ),
          ),
          const SizedBox(height: 12),
          ...order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _itemTile(item, isDark, primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(bool isDark, {required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE8E8E8),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(children: children),
    );
  }

  Widget _row(String label, String value, Color primary, bool isDark,
      {Color? valueColor, bool valueBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: valueBold ? FontWeight.w800 : FontWeight.w600,
                color: valueColor ?? primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider(bool isDark) {
    return Divider(
      height: 1,
      thickness: 1,
      color: isDark ? Colors.white10 : const Color(0xFFEEEEEE),
    );
  }

  Widget _itemTile(CartItem item, bool isDark, Color primary) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE8E8E8),
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: CachedNetworkImage(
              imageUrl: item.imageUrl,
              width: 56,
              height: 56,
              fit: BoxFit.cover,
              errorWidget: (context, url, err) => Container(
                width: 56,
                height: 56,
                color: isDark ? Colors.white10 : Colors.grey.shade200,
                child: Icon(Icons.image_not_supported_outlined,
                    color: isDark ? Colors.white38 : Colors.grey),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: primary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Qty ${item.quantity}',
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
          Text(
            '\$${item.totalPrice.toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: primary,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
