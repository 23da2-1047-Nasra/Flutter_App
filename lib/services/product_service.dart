import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';
import '../models/search_filters.dart';
import 'advanced_search_service.dart';

class ProductService {
  final CollectionReference<Map<String, dynamic>> _productsCollection =
      FirebaseFirestore.instance.collection('products');
  final AdvancedSearchService _advancedSearch = AdvancedSearchService();

  String _normKey(String value) {
    // Make matching resilient to casing and common unicode punctuation
    // differences (e.g. smart quotes) plus repeated whitespace.
    return value
        .trim()
        .toLowerCase()
        .replaceAll('’', '\'')
        .replaceAll('‘', '\'')
        .replaceAll('\u00A0', ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  String _cleanId(String value) => value.trim();

  /// Parses documents without relying on [orderBy], so items are not dropped when
  /// `createdAt` is missing and composite indexes are not required for category filters.
  List<Product> _docsToSortedProducts(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final list = <Product>[];
    for (final doc in docs) {
      try {
        list.add(Product.fromFirestore(doc.data(), doc.id));
      } catch (_) {
        // Skip malformed documents so the rest of the catalog still loads.
      }
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<Product> _docsToProductsInQueryOrder(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final list = <Product>[];
    for (final doc in docs) {
      try {
        list.add(Product.fromFirestore(doc.data(), doc.id));
      } catch (_) {}
    }
    return list;
  }

  Stream<List<Product>> getProducts() {
    return _productsCollection.snapshots().map(
          (snapshot) => _docsToSortedProducts(snapshot.docs),
        );
  }

  Stream<List<Product>> getProductsByCategory(String category) {
    final target = _normKey(category);
    if (target.isEmpty) return Stream.value(const <Product>[]);

    // Firestore equality matching is case-sensitive, so do a client-side
    // filter to avoid missing products when stored values differ in casing
    // or punctuation.
    return getProducts().map(
      (products) => products
          .where((p) => _normKey(p.category) == target)
          .toList(growable: false),
    );
  }

  Stream<List<Product>> getProductsBySubcategory({
    required String category,
    required String subcategory,
  }) {
    final targetCategory = _normKey(category);
    final targetSubcategory = _normKey(subcategory);
    if (targetCategory.isEmpty || targetSubcategory.isEmpty) {
      return Stream.value(const <Product>[]);
    }

    // Client-side filtering avoids Firestore "isEqualTo" case-sensitivity.
    return getProducts().map((products) {
      return products
          .where((p) =>
              _normKey(p.category) == targetCategory &&
              _normKey(p.subcategory) == targetSubcategory)
          .toList(growable: false);
    });
  }

  Future<Product?> getProductById(String productId) async {
    final id = _cleanId(productId);
    if (id.isEmpty) return null;

    final doc = await _productsCollection.doc(id).get();
    if (doc.exists && doc.data() != null) {
      try {
        return Product.fromFirestore(doc.data()!, doc.id);
      } catch (_) {
        return null;
      }
    }

    // Fallback: if older documents stored ids in other fields.
    try {
      final q1 = await _productsCollection.where('productId', isEqualTo: id).limit(1).get();
      if (q1.docs.isNotEmpty) {
        final d = q1.docs.first;
        return Product.fromFirestore(d.data(), d.id);
      }
    } catch (_) {}

    try {
      final q2 = await _productsCollection.where('id', isEqualTo: id).limit(1).get();
      if (q2.docs.isNotEmpty) {
        final d = q2.docs.first;
        return Product.fromFirestore(d.data(), d.id);
      }
    } catch (_) {}

    return null;
  }

  /// Batch fetch products by Firestore document id.
  /// Splits into chunks because `whereIn` supports max 10 values.
  /// Preserves [ids] order; falls back to [getProductById] when the id is not
  /// a document id (some wishlists store `productId` field values).
  Future<List<Product>> getProductsByIds(List<String> ids) async {
    final cleaned = ids.map(_cleanId).where((e) => e.isNotEmpty).toList();
    if (cleaned.isEmpty) return const <Product>[];

    const chunkSize = 10;
    final byDocId = <String, Product>{};
    for (var i = 0; i < cleaned.length; i += chunkSize) {
      final chunk = cleaned.sublist(
        i,
        i + chunkSize > cleaned.length ? cleaned.length : i + chunkSize,
      );
      final snap = await _productsCollection
          .where(FieldPath.documentId, whereIn: chunk)
          .get();
      for (final doc in snap.docs) {
        try {
          byDocId[doc.id] = Product.fromFirestore(doc.data(), doc.id);
        } catch (_) {}
      }
    }

    final ordered = <Product>[];
    final seenProductIds = <String>{};
    for (final id in cleaned) {
      var p = byDocId[id];
      if (p == null) {
        p = await getProductById(id);
        if (p != null) byDocId[p.id] = p;
      }
      if (p != null && seenProductIds.add(p.id)) ordered.add(p);
    }
    return ordered;
  }

  Future<bool> addProduct(Product product) async {
    try {
      await _productsCollection.doc(product.id).set(product.toFirestore());
      return true;
    } catch (e) {
      print('Error adding product: $e');
      return false;
    }
  }

  Future<bool> updateProduct(Product product) async {
    try {
      await _productsCollection.doc(product.id).update(product.toFirestore());
      return true;
    } catch (e) {
      print('Error updating product: $e');
      return false;
    }
  }

  Future<bool> deleteProduct(String productId) async {
    try {
      await _productsCollection.doc(productId).delete();
      return true;
    } catch (e) {
      print('Error deleting product: $e');
      return false;
    }
  }

  Future<List<String>> getCategories() async {
    final snapshot = await _productsCollection.get();
    final categories = <String>{};
    for (final doc in snapshot.docs) {
      final c = doc.data()['category']?.toString() ?? '';
      if (c.isNotEmpty) categories.add(c);
    }
    return categories.toList();
  }

  Stream<List<Product>> searchProducts(String query) {
    return _productsCollection
        .where('name', isGreaterThanOrEqualTo: query)
        .where('name', isLessThanOrEqualTo: '$query\uf8ff')
        .orderBy('name')
        .snapshots()
        .map((snapshot) => _docsToProductsInQueryOrder(snapshot.docs));
  }

  Stream<List<Product>> getProductsByBrandId(
    String brandId, {
    int? limit,
  }) {
    if (brandId.isEmpty) {
      return Stream.value([]);
    }
    Query<Map<String, dynamic>> q =
        _productsCollection.where('brandId', isEqualTo: brandId);
    if (limit != null) {
      q = q.limit(limit);
    }
    return q.snapshots().map((snapshot) => _docsToSortedProducts(snapshot.docs));
  }

  Stream<List<Product>> getRecommendedProducts({int limit = 24}) {
    return _productsCollection
        .where('recommended', isEqualTo: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => _docsToSortedProducts(snapshot.docs));
  }

  /// Client-side filter when Firestore query is not used.
  List<Product> filterProducts(
    List<Product> all, {
    required String categoryTab,
    required String search,
  }) {
    final q = search.trim();
    return _advancedSearch.search(
      all,
      SearchFilters(
        query: search,
        category: categoryTab,
        sort: q.isEmpty ? SearchSort.newest : SearchSort.relevance,
      ),
    );
  }
}
