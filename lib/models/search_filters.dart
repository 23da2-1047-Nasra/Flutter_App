/// Filters and sort options for catalog search.
class SearchFilters {
  final String query;
  final String category;
  final String subcategory;
  final String brandId;
  final double? minPrice;
  final double? maxPrice;
  final bool inStockOnly;
  final bool onSaleOnly;
  final SearchSort sort;

  const SearchFilters({
    this.query = '',
    this.category = 'All',
    this.subcategory = '',
    this.brandId = '',
    this.minPrice,
    this.maxPrice,
    this.inStockOnly = false,
    this.onSaleOnly = false,
    this.sort = SearchSort.relevance,
  });

  SearchFilters copyWith({
    String? query,
    String? category,
    String? subcategory,
    String? brandId,
    double? minPrice,
    double? maxPrice,
    bool? inStockOnly,
    bool? onSaleOnly,
    SearchSort? sort,
    bool clearMinPrice = false,
    bool clearMaxPrice = false,
    bool clearSubcategory = false,
    bool clearBrandId = false,
  }) {
    return SearchFilters(
      query: query ?? this.query,
      category: category ?? this.category,
      subcategory: clearSubcategory ? '' : (subcategory ?? this.subcategory),
      brandId: clearBrandId ? '' : (brandId ?? this.brandId),
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      inStockOnly: inStockOnly ?? this.inStockOnly,
      onSaleOnly: onSaleOnly ?? this.onSaleOnly,
      sort: sort ?? this.sort,
    );
  }

  bool get hasActiveFilters =>
      (category.isNotEmpty && category != 'All') ||
      subcategory.isNotEmpty ||
      brandId.isNotEmpty ||
      minPrice != null ||
      maxPrice != null ||
      inStockOnly ||
      onSaleOnly ||
      sort != SearchSort.relevance;
}

enum SearchSort {
  relevance,
  newest,
  priceLow,
  priceHigh,
  name,
}

extension SearchSortLabel on SearchSort {
  String get label {
    switch (this) {
      case SearchSort.relevance:
        return 'Relevance';
      case SearchSort.newest:
        return 'Newest';
      case SearchSort.priceLow:
        return 'Price: Low to High';
      case SearchSort.priceHigh:
        return 'Price: High to Low';
      case SearchSort.name:
        return 'Name A–Z';
    }
  }
}
