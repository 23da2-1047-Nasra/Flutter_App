import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'cart_item.dart';

class Order {
  final String id;
  final String userId;
  final List<CartItem> items;
  final double totalAmount;
  final String status;
  final String shippingAddress;
  final DateTime createdAt;
  final DateTime? deliveredAt;
  /// Human-friendly id shown in UI (e.g. CWT0012).
  final String displayOrderId;
  /// When the current status was reached.
  final DateTime statusDate;
  /// Estimated or actual shipping date for display.
  final DateTime? shippingDate;
  final double subtotal;
  final double shippingFee;
  final double taxAmount;
  final String paymentMethod;
  final String promoCode;

  Order({
    required this.id,
    required this.userId,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.shippingAddress,
    required this.createdAt,
    this.deliveredAt,
    required this.displayOrderId,
    required this.statusDate,
    this.shippingDate,
    this.subtotal = 0,
    this.shippingFee = 0,
    this.taxAmount = 0,
    this.paymentMethod = 'cash_on_delivery',
    this.promoCode = '',
  });

  static DateTime _parseDate(dynamic v, DateTime fallback) {
    if (v == null) return fallback;
    if (v is Timestamp) return v.toDate();
    if (v is String && v.isNotEmpty) {
      return DateTime.tryParse(v) ?? fallback;
    }
    return fallback;
  }

  static DateTime? _parseDateNullable(dynamic v) {
    if (v == null) return null;
    if (v is Timestamp) return v.toDate();
    if (v is String && v.isNotEmpty) return DateTime.tryParse(v);
    return null;
  }

  factory Order.fromFirestore(Map<String, dynamic> data, String id) {
    final itemsData = data['items'] as List<dynamic>?;
    final items = itemsData
            ?.map((item) =>
                CartItem.fromFirestore(item as Map<String, dynamic>))
            .toList() ??
        [];

    final createdAt =
        _parseDate(data['createdAt'], DateTime.now());
    final total = (data['totalAmount'] ?? 0).toDouble();

    return Order(
      id: id,
      userId: data['userId'] ?? '',
      items: items,
      totalAmount: total,
      status: data['status'] ?? 'pending',
      shippingAddress: data['shippingAddress'] ?? '',
      createdAt: createdAt,
      deliveredAt: _parseDateNullable(data['deliveredAt']),
      displayOrderId: (data['displayOrderId'] ?? '').toString().isNotEmpty
          ? data['displayOrderId'].toString()
          : _fallbackDisplayId(id),
      statusDate: _parseDate(data['statusDate'], createdAt),
      shippingDate: _parseDateNullable(data['shippingDate']),
      subtotal: (data['subtotal'] ?? total).toDouble(),
      shippingFee: (data['shippingFee'] ?? 0).toDouble(),
      taxAmount: (data['taxAmount'] ?? 0).toDouble(),
      paymentMethod: (data['paymentMethod'] ?? 'cash_on_delivery').toString(),
      promoCode: (data['promoCode'] ?? '').toString(),
    );
  }

  static String _fallbackDisplayId(String docId) {
    if (docId.length >= 4) {
      return 'CWT${docId.substring(docId.length - 4).toUpperCase()}';
    }
    return 'CWT${(1000 + Random().nextInt(9000))}';
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'items': items.map((item) => item.toFirestore()).toList(),
      'totalAmount': totalAmount,
      'subtotal': subtotal,
      'shippingFee': shippingFee,
      'taxAmount': taxAmount,
      'paymentMethod': paymentMethod,
      'promoCode': promoCode,
      'status': status,
      'shippingAddress': shippingAddress,
      'createdAt': Timestamp.fromDate(createdAt),
      'deliveredAt':
          deliveredAt != null ? Timestamp.fromDate(deliveredAt!) : null,
      'displayOrderId': displayOrderId,
      'statusDate': Timestamp.fromDate(statusDate),
      'shippingDate':
          shippingDate != null ? Timestamp.fromDate(shippingDate!) : null,
    };
  }
}

enum OrderStatus {
  pending,
  processing,
  shipped,
  delivered,
  cancelled,
}

extension OrderStatusExtension on OrderStatus {
  String get displayName {
    switch (this) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.processing:
        return 'Processing';
      case OrderStatus.shipped:
        return 'Shipment on the way';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }
}
