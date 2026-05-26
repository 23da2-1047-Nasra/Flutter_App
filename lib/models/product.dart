import 'package:cloud_firestore/cloud_firestore.dart';

class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  /// Additional gallery images from Firestore (used on Product Details page).
  /// Expected to contain up to 4 items, but UI will gracefully handle any length.
  final List<String> subImageUrls;
  final String category;
  final String subcategory;
  final int stock;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String brandId;
  final String brandName;
  /// Optional list/compare-at price (shown struck through when higher than [price]).
  final double? compareAtPrice;
  /// When set and greater than [price], UI can show a range (e.g. variants).
  final double? priceMax;
  /// Precomputed discount for badges; if 0, UI may derive from [compareAtPrice].
  final int discountPercent;
  final bool recommended;
  /// Mirrored from brand for product cards when [Brand] is not loaded.
  final bool brandVerified;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    this.subImageUrls = const [],
    required this.category,
    this.subcategory = '',
    required this.stock,
    required this.tags,
    required this.createdAt,
    required this.updatedAt,
    this.brandId = '',
    this.brandName = '',
    this.compareAtPrice,
    this.priceMax,
    this.discountPercent = 0,
    this.recommended = false,
    this.brandVerified = false,
  });

  int get effectiveDiscountPercent {
    if (discountPercent > 0) return discountPercent.clamp(1, 99);
    final cmp = compareAtPrice;
    if (cmp != null && cmp > price && cmp > 0) {
      return (((cmp - price) / cmp) * 100).round().clamp(1, 99);
    }
    return 0;
  }

  static int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value.toString()) ?? 0;
  }

  static DateTime _parseDate(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (_) {
        return DateTime.now();
      }
    }
    return DateTime.now();
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static List<String> _parseStringList(dynamic value) {
    if (value == null) return const [];
    if (value is List) {
      return value
          .map((e) {
            if (e == null) return '';
            if (e is String) return e;
            if (e is Map) {
              final url = e['url'] ?? e['imageUrl'] ?? e['downloadUrl'];
              return url?.toString() ?? '';
            }
            return e.toString();
          })
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(growable: false);
    }
    return const [];
  }

  factory Product.fromFirestore(Map<String, dynamic> data, String id) {
    final priceVal = data['price'];
    double price = 0;
    if (priceVal is num) price = priceVal.toDouble();

    // Support a few common field names without breaking older data.
    final subImagesRaw = data['subImageUrls'] ??
        data['subImages'] ??
        data['subProductImages'] ??
        data['subProductImageUrls'] ??
        data['sub_product_images'] ??
        data['images'] ??
        data['gallery'] ??
        data['galleryUrls'];
    final subImages = _parseStringList(subImagesRaw);

    return Product(
      id: id,
      name: data['name']?.toString() ?? '',
      description: data['description']?.toString() ?? '',
      price: price,
      imageUrl: data['imageUrl']?.toString() ?? '',
      subImageUrls: subImages,
      category: data['category']?.toString() ?? '',
      subcategory: data['subcategory']?.toString() ?? '',
      stock: _parseInt(data['stock']),
      tags: () {
        final rawTags = data['tags'];
        if (rawTags is List) {
          return rawTags
              .map<String>((e) => e.toString())
              .toList(growable: false);
        }
        if (rawTags == null) return const <String>[];
        // Be permissive: if tags are stored as a single string, still allow it.
        final s = rawTags.toString().trim();
        return s.isEmpty ? const <String>[] : <String>[s];
      }(),
      createdAt: _parseDate(data['createdAt']),
      updatedAt: _parseDate(data['updatedAt']),
      brandId: data['brandId']?.toString() ?? '',
      brandName: data['brandName']?.toString() ?? '',
      compareAtPrice: _parseDouble(data['compareAtPrice']),
      priceMax: _parseDouble(data['priceMax']),
      discountPercent: _parseInt(data['discountPercent']),
      recommended: data['recommended'] == true,
      brandVerified: data['brandVerified'] == true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'imageUrl': imageUrl,
      if (subImageUrls.isNotEmpty) 'subImageUrls': subImageUrls,
      'category': category,
      'subcategory': subcategory,
      'stock': stock,
      'tags': tags,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'brandId': brandId,
      'brandName': brandName,
      if (compareAtPrice != null) 'compareAtPrice': compareAtPrice,
      if (priceMax != null) 'priceMax': priceMax,
      'discountPercent': discountPercent,
      'recommended': recommended,
      'brandVerified': brandVerified,
    };
  }

  Product copyWith({
    String? id,
    String? name,
    String? description,
    double? price,
    String? imageUrl,
    List<String>? subImageUrls,
    String? category,
    String? subcategory,
    int? stock,
    List<String>? tags,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? brandId,
    String? brandName,
    double? compareAtPrice,
    double? priceMax,
    int? discountPercent,
    bool? recommended,
    bool? brandVerified,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      subImageUrls: subImageUrls ?? this.subImageUrls,
      category: category ?? this.category,
      subcategory: subcategory ?? this.subcategory,
      stock: stock ?? this.stock,
      tags: tags ?? this.tags,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      brandId: brandId ?? this.brandId,
      brandName: brandName ?? this.brandName,
      compareAtPrice: compareAtPrice ?? this.compareAtPrice,
      priceMax: priceMax ?? this.priceMax,
      discountPercent: discountPercent ?? this.discountPercent,
      recommended: recommended ?? this.recommended,
      brandVerified: brandVerified ?? this.brandVerified,
    );
  }
}
