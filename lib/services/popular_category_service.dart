import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/popular_category.dart';

class PopularCategoryService {
  final CollectionReference<Map<String, dynamic>> _collection =
      FirebaseFirestore.instance.collection('popular_categories');

  Stream<List<PopularCategory>> watchPopularCategories() {
    return _collection.snapshots().map((snapshot) {
      final categories = <PopularCategory>[];
      for (final doc in snapshot.docs) {
        try {
          categories.add(PopularCategory.fromFirestore(doc.data(), doc.id));
        } catch (_) {}
      }
      categories.sort((a, b) => a.order.compareTo(b.order));
      return categories
          .where((c) => c.enabled && c.name.isNotEmpty)
          .toList(growable: false);
    });
  }
}

