class CartItem {
  final String productId;
  final String name;
  final double price;
  final String imageUrl;
  int quantity;
  final String category;

  CartItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.imageUrl,
    required this.quantity,
    required this.category,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'productId': productId,
      'name': name,
      'price': price,
      'imageUrl': imageUrl,
      'quantity': quantity,
      'category': category,
    };
  }

  factory CartItem.fromFirestore(Map<String, dynamic> data) {
    double parseDouble(dynamic v) {
      if (v == null) return 0.0;
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? 0.0;
      return double.tryParse(v.toString()) ?? 0.0;
    }

    int parseInt(dynamic v, {int fallback = 1}) {
      if (v == null) return fallback;
      if (v is int) return v;
      if (v is num) return v.round();
      if (v is String) return int.tryParse(v) ?? fallback;
      return int.tryParse(v.toString()) ?? fallback;
    }

    return CartItem(
      productId: data['productId'] ?? '',
      name: data['name'] ?? '',
      price: parseDouble(data['price']),
      imageUrl: data['imageUrl'] ?? '',
      quantity: parseInt(data['quantity'], fallback: 1),
      category: data['category'] ?? '',
    );
  }

  CartItem copyWith({
    String? productId,
    String? name,
    double? price,
    String? imageUrl,
    int? quantity,
    String? category,
  }) {
    return CartItem(
      productId: productId ?? this.productId,
      name: name ?? this.name,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      quantity: quantity ?? this.quantity,
      category: category ?? this.category,
    );
  }

  double get totalPrice => price * quantity;
}
