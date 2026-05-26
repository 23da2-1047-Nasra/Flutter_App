import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/subcategory.dart';

class SubcategoryService {
  final CollectionReference<Map<String, dynamic>> _collection =
      FirebaseFirestore.instance.collection('subcategories');

  String _normKey(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll('’', '\'')
        .replaceAll('‘', '\'')
        .replaceAll('\u00A0', ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Only subcategories for this parent (server-side filter — fast on mobile vs
  /// streaming the entire collection). Matches `parentCategory` or legacy `category`.
  Stream<List<Subcategory>> watchByParentCategory(String parentCategory) {
    final target = _normKey(parentCategory);
    if (target.isEmpty) return Stream.value(const <Subcategory>[]);

    // Firestore equality is case-sensitive, which can make it look like some
    // subcategories are "missing". Filtering client-side guarantees we show
    // everything that matches the selected parent, regardless of casing or
    // punctuation differences.
    return _collection.snapshots().map((snapshot) {
      return _dedupeAndSort(snapshot.docs)
          .where((e) => _normKey(e.parentCategory) == target)
          .toList(growable: false);
    });
  }

  List<Subcategory> _dedupeAndSort(Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    final seen = <String, Subcategory>{};

    for (final doc in docs) {
      try {
        final item = Subcategory.fromFirestore(doc.data(), doc.id);
        if (!item.enabled || item.name.trim().isEmpty) continue;

        final parent = _normKey(item.parentCategory);
        final nameKey = _normKey(item.name);
        final key = '$parent::$nameKey';
        final existing = seen[key];
        if (existing == null) {
          seen[key] = item;
        } else {
          seen[key] = (item.order < existing.order) ? item : existing;
        }
      } catch (_) {
        // Skip malformed documents.
      }
    }

    final items = seen.values.toList();
    items.sort((a, b) => a.order.compareTo(b.order));
    return items;
  }

  /// One entry per subcategory name (for the Store "All" tab).
  List<Subcategory> _dedupeByNameOnly(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final seen = <String, Subcategory>{};

    for (final doc in docs) {
      try {
        final item = Subcategory.fromFirestore(doc.data(), doc.id);
        if (!item.enabled || item.name.trim().isEmpty) continue;

        final key = _normKey(item.name);
        final existing = seen[key];
        if (existing == null) {
          seen[key] = item;
        } else {
          seen[key] = (item.order < existing.order) ? item : existing;
        }
      } catch (_) {
        // Skip malformed documents.
      }
    }

    final items = seen.values.toList();
    items.sort((a, b) => a.order.compareTo(b.order));
    return items;
  }

  /// Streams all enabled subcategories regardless of parent category.
  Stream<List<Subcategory>> watchAllEnabled() {
    return _collection.snapshots().map((s) => _dedupeByNameOnly(s.docs));
  }
}
