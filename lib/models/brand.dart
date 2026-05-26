class Brand {
  final String id;
  final String name;
  final String logoUrl;
  final bool verified;
  final bool featured;
  /// Tab category name this brand is listed under (e.g. Sports).
  final String category;
  final int productCount;

  Brand({
    required this.id,
    required this.name,
    required this.logoUrl,
    required this.verified,
    required this.featured,
    required this.category,
    required this.productCount,
  });

  factory Brand.fromFirestore(Map<String, dynamic> data, String id) {
    return Brand(
      id: id,
      name: data['name'] ?? '',
      logoUrl: data['logoUrl'] ?? '',
      verified: data['verified'] == true,
      featured: data['featured'] == true,
      category: data['category'] ?? '',
      productCount: (data['productCount'] ?? 0) is int
          ? data['productCount'] as int
          : int.tryParse('${data['productCount'] ?? 0}') ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'logoUrl': logoUrl,
      'verified': verified,
      'featured': featured,
      'category': category,
      'productCount': productCount,
    };
  }
}
