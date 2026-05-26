import '../models/product.dart';
import '../models/search_filters.dart';

class ScoredProduct {
  final Product product;
  final double score;

  const ScoredProduct({required this.product, required this.score});
}

/// Client-side search with relevance scoring and rich filters.
class AdvancedSearchService {
  String _normKey(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll('’', '\'')
        .replaceAll('‘', '\'')
        .replaceAll('\u00A0', ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  List<String> _tokens(String query) {
    return query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
  }

  double _scoreProduct(Product p, List<String> tokens) {
    if (tokens.isEmpty) return 0;

    final name = _normKey(p.name);
    final category = _normKey(p.category);
    final subcategory = _normKey(p.subcategory);
    final brand = _normKey(p.brandName);
    final description = _normKey(p.description);
    final tags = p.tags.map(_normKey).join(' ');
    final haystack = '$name $category $subcategory $brand $description $tags';

    var score = 0.0;
    for (final token in tokens) {
      var tokenScore = 0.0;
      if (name == token) {
        tokenScore = 120;
      } else if (name.startsWith(token)) {
        tokenScore = 90;
      } else if (name.contains(token)) {
        tokenScore = 70;
      } else if (brand == token || brand.contains(token)) {
        tokenScore = 55;
      } else if (category == token || category.contains(token)) {
        tokenScore = 45;
      } else if (subcategory == token || subcategory.contains(token)) {
        tokenScore = 40;
      } else if (tags.contains(token)) {
        tokenScore = 35;
      } else if (description.contains(token)) {
        tokenScore = 25;
      } else if (haystack.contains(token)) {
        tokenScore = 15;
      }

      if (tokenScore <= 0) return -1;
      score += tokenScore;
    }

    if (p.recommended) score += 4;
    if (p.effectiveDiscountPercent > 0) score += 2;
    return score;
  }

  bool _matchesFilters(Product p, SearchFilters filters) {
    if (filters.category.isNotEmpty &&
        filters.category != 'All' &&
        _normKey(p.category) != _normKey(filters.category)) {
      return false;
    }

    if (filters.subcategory.isNotEmpty &&
        _normKey(p.subcategory) != _normKey(filters.subcategory)) {
      return false;
    }

    if (filters.brandId.isNotEmpty && p.brandId != filters.brandId) {
      return false;
    }

    if (filters.inStockOnly && p.stock <= 0) return false;

    if (filters.onSaleOnly && p.effectiveDiscountPercent <= 0) {
      return false;
    }

    final min = filters.minPrice;
    if (min != null && p.price < min) return false;

    final max = filters.maxPrice;
    if (max != null && p.price > max) return false;

    return true;
  }

  void _sortResults(List<ScoredProduct> items, SearchSort sort) {
    switch (sort) {
      case SearchSort.relevance:
        items.sort((a, b) => b.score.compareTo(a.score));
        break;
      case SearchSort.newest:
        items.sort(
          (a, b) => b.product.createdAt.compareTo(a.product.createdAt),
        );
        break;
      case SearchSort.priceLow:
        items.sort((a, b) => a.product.price.compareTo(b.product.price));
        break;
      case SearchSort.priceHigh:
        items.sort((a, b) => b.product.price.compareTo(a.product.price));
        break;
      case SearchSort.name:
        items.sort(
          (a, b) => a.product.name
              .toLowerCase()
              .compareTo(b.product.name.toLowerCase()),
        );
        break;
    }
  }

  List<Product> search(List<Product> catalog, SearchFilters filters) {
    final tokens = _tokens(filters.query);
    final scored = <ScoredProduct>[];

    for (final product in catalog) {
      if (!_matchesFilters(product, filters)) continue;

      if (tokens.isEmpty) {
        scored.add(ScoredProduct(product: product, score: 0));
        continue;
      }

      final score = _scoreProduct(product, tokens);
      if (score >= 0) {
        scored.add(ScoredProduct(product: product, score: score));
      }
    }

    _sortResults(scored, filters.sort);
    return scored.map((e) => e.product).toList(growable: false);
  }

  List<String> suggestQueries(List<Product> catalog, String input, {int limit = 6}) {
    final q = _normKey(input);
    if (q.length < 2) return const [];

    final suggestions = <String>{};
    for (final p in catalog) {
      final name = p.name.trim();
      if (_normKey(name).contains(q)) suggestions.add(name);
      final brand = p.brandName.trim();
      if (brand.isNotEmpty && _normKey(brand).contains(q)) {
        suggestions.add(brand);
      }
      if (suggestions.length >= limit) break;
    }

    final list = suggestions.toList();
    list.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list.take(limit).toList(growable: false);
  }
}
