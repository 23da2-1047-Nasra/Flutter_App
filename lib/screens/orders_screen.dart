import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/order.dart';
import '../services/cart_service.dart';
import '../theme/app_theme.dart';
import 'order_detail_screen.dart';

/// My Orders — layout aligned with the reference (cards, status row, order / shipping row).
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  static const Color _statusAccent = AppColors.accentBlue;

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
    final cartService = Provider.of<CartService>(context);
    final dateFmt = DateFormat('dd MMM yyyy');

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: isDark ? Colors.white : Colors.black87,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'My Orders',
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black87,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<List<Order>>(
        stream: cartService.getUserOrders(),
        builder: (context, snapshot) {
          final showInitialLoading = snapshot.connectionState ==
                  ConnectionState.waiting &&
              !snapshot.hasData;
          if (showInitialLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Could not load orders.',
                      style: TextStyle(
                        color: isDark
                            ? Colors.white70
                            : AppColors.lightSecondaryText,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${snapshot.error}',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white38 : Colors.grey.shade600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }
          final orders = snapshot.data ?? [];
          if (orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 72,
                    color: isDark ? Colors.white24 : Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No orders yet',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white70 : Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () =>
                        Navigator.of(context).pushNamedAndRemoveUntil(
                      '/home',
                      (r) => false,
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accentBlue,
                    ),
                    child: const Text('Start shopping'),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: orders.length,
            separatorBuilder: (context, index) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final order = orders[index];
              final shipDate =
                  order.shippingDate ?? order.createdAt.add(const Duration(days: 7));
              return _OrderCard(
                isDark: isDark,
                statusText: _statusLabel(order.status),
                statusDate: dateFmt.format(order.statusDate),
                orderId: order.displayOrderId,
                shippingDate: dateFmt.format(shipDate),
                statusAccent: _statusAccent,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => OrderDetailScreen(order: order),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final bool isDark;
  final String statusText;
  final String statusDate;
  final String orderId;
  final String shippingDate;
  final Color statusAccent;
  final VoidCallback onTap;

  const _OrderCard({
    required this.isDark,
    required this.statusText,
    required this.statusDate,
    required this.orderId,
    required this.shippingDate,
    required this.statusAccent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = isDark ? Colors.white : Colors.black87;
    final iconColor = isDark ? Colors.white70 : AppColors.lightSecondaryText;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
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
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.local_shipping_outlined,
                      size: 22,
                      color: iconColor,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            statusText,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: statusAccent,
                              height: 1.2,
                            ),
                          ),
                          Text(
                            statusDate,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: primary,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_right_rounded,
                      color: iconColor,
                      size: 26,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _bottomMeta(
                        icon: Icons.local_offer_outlined,
                        label: 'Order',
                        value: orderId,
                        isDark: isDark,
                        primary: primary,
                        iconColor: iconColor,
                      ),
                    ),
                    Expanded(
                      child: _bottomMeta(
                        icon: Icons.calendar_month_outlined,
                        label: 'Shipping Date',
                        value: shippingDate,
                        isDark: isDark,
                        primary: primary,
                        iconColor: iconColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bottomMeta({
    required IconData icon,
    required String label,
    required String value,
    required bool isDark,
    required Color primary,
    required Color iconColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: primary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
