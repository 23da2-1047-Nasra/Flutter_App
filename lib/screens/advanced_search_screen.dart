import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/brand.dart';
import '../models/popular_category.dart';
import '../models/product.dart';
import '../models/search_filters.dart';
import '../services/advanced_search_service.dart';
import '../services/currency_service.dart';
import '../services/popular_category_service.dart';
import '../services/product_service.dart';
import '../services/store_data_service.dart';
import '../theme/app_theme.dart';
import '../widgets/home/products_grid.dart';

/// Full-screen search with filters, relevance ranking, and live suggestions.
class AdvancedSearchScreen extends StatefulWidget {
  final String initialQuery;
  final String initialCategory;

  const AdvancedSearchScreen({
    super.key,
    this.initialQuery = '',
    this.initialCategory = 'All',
  });

  @override
  State<AdvancedSearchScreen> createState() => _AdvancedSearchScreenState();
}

class _AdvancedSearchScreenState extends State<AdvancedSearchScreen> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  final _productService = ProductService();
  final _searchService = AdvancedSearchService();
  final _popularCategoryService = PopularCategoryService();
  final _storeData = StoreDataService();

  late SearchFilters _filters;

  @override
  void initState() {
    super.initState();
    _filters = SearchFilters(
      query: widget.initialQuery,
      category: widget.initialCategory,
    );
    _searchController.text = widget.initialQuery;
    _searchController.addListener(_onQueryChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onQueryChanged);
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _onQueryChanged() {
    setState(() {
      _filters = _filters.copyWith(query: _searchController.text);
    });
  }

  void _applyFilters(SearchFilters next) {
    setState(() => _filters = next);
  }

  Future<void> _openCategoryPicker(List<String> categories) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => _PickerSheet(
        title: 'Category',
        selected: _filters.category,
        optionValues: categories,
        optionLabels: categories,
      ),
    );
    if (picked != null && mounted) {
      _applyFilters(
        _filters.copyWith(
          category: picked,
          clearSubcategory: true,
          clearBrandId: true,
        ),
      );
    }
  }

  Future<void> _openBrandPicker(List<Brand> brands) async {
    final ids = <String>[''];
    final labels = <String>['Any brand'];
    for (final b in brands) {
      ids.add(b.id);
      labels.add(b.name);
    }
    final selectedLabel = () {
      if (_filters.brandId.isEmpty) return 'Any brand';
      for (var i = 0; i < ids.length; i++) {
        if (ids[i] == _filters.brandId) return labels[i];
      }
      return 'Any brand';
    }();

    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => _PickerSheet(
        title: 'Brand',
        selected: selectedLabel,
        optionValues: ids,
        optionLabels: labels,
      ),
    );
    if (picked != null && mounted) {
      _applyFilters(
        _filters.copyWith(brandId: picked, clearBrandId: picked.isEmpty),
      );
    }
  }

  Future<void> _openSortPicker() async {
    final picked = await showModalBottomSheet<SearchSort>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: Text(
                'Sort by',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ),
            ...SearchSort.values.map(
              (s) => ListTile(
                title: Text(s.label),
                trailing: _filters.sort == s
                    ? const Icon(Icons.check_rounded, color: AppColors.accentBlue)
                    : null,
                onTap: () => Navigator.pop(ctx, s),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null && mounted) {
      _applyFilters(_filters.copyWith(sort: picked));
    }
  }

  Future<void> _openPriceFilter() async {
    final minCtrl = TextEditingController(
      text: _filters.minPrice?.toStringAsFixed(0) ?? '',
    );
    final maxCtrl = TextEditingController(
      text: _filters.maxPrice?.toStringAsFixed(0) ?? '',
    );
    final currency = context.read<CurrencyService>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
            top: 8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Price range (${currency.currency})',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: minCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Min',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text('–'),
                  ),
                  Expanded(
                    child: TextField(
                      controller: maxCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Max',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Apply'),
              ),
              TextButton(
                onPressed: () {
                  minCtrl.clear();
                  maxCtrl.clear();
                  Navigator.pop(ctx, true);
                },
                child: const Text('Clear price'),
              ),
            ],
          ),
        );
      },
    );

    if (saved == true && mounted) {
      double? parse(String s) {
        final t = s.trim();
        if (t.isEmpty) return null;
        return double.tryParse(t);
      }

      final min = parse(minCtrl.text);
      final max = parse(maxCtrl.text);
      _applyFilters(
        _filters.copyWith(
          minPrice: min,
          maxPrice: max,
          clearMinPrice: min == null,
          clearMaxPrice: max == null,
        ),
      );
    }
    minCtrl.dispose();
    maxCtrl.dispose();
  }

  int _imageCacheWidth(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    const horizontalPadding = 16.0;
    const crossAxisSpacing = 10.0;
    final cardWidth =
        ((size.width - (horizontalPadding * 2) - crossAxisSpacing) / 2)
            .clamp(120.0, 320.0);
    return (cardWidth * dpr).round();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final imageCacheWidth = _imageCacheWidth(context);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        title: const Text('Search'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocus,
              autofocus: widget.initialQuery.isEmpty,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _searchFocus.unfocus(),
              decoration: InputDecoration(
                hintText: 'Search products, brands, categories…',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchController.clear();
                          _applyFilters(_filters.copyWith(query: ''));
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          StreamBuilder<List<PopularCategory>>(
            stream: _popularCategoryService.watchPopularCategories(),
            builder: (context, catSnap) {
              final categories = <String>['All'];
              final fromDb = catSnap.data ?? [];
              if (fromDb.isEmpty) {
                categories.addAll([
                  'Women',
                  'Men',
                  'Accessories',
                  'Footwear',
                  'Kids',
                ]);
              } else {
                for (final c in fromDb) {
                  final n = c.name.trim();
                  if (n.isNotEmpty) categories.add(n);
                }
              }

              return StreamBuilder<List<Brand>>(
                stream: _storeData.brandsStream(),
                builder: (context, brandSnap) {
                  final allBrands = brandSnap.data ?? [];
                  final brandsForCategory = allBrands
                      .where(
                        (b) =>
                            _filters.category == 'All' ||
                            b.category.toLowerCase() ==
                                _filters.category.toLowerCase(),
                      )
                      .toList();

                  return _FilterBar(
                    filters: _filters,
                    onCategory: () => _openCategoryPicker(categories),
                    onBrand: () => _openBrandPicker(brandsForCategory),
                    onPrice: _openPriceFilter,
                    onSort: _openSortPicker,
                    onInStock: (v) =>
                        _applyFilters(_filters.copyWith(inStockOnly: v)),
                    onOnSale: (v) =>
                        _applyFilters(_filters.copyWith(onSaleOnly: v)),
                    onClear: () {
                      _searchController.clear();
                      _applyFilters(const SearchFilters());
                    },
                  );
                },
              );
            },
          ),
          Expanded(
            child: StreamBuilder<List<Product>>(
              stream: _productService.getProducts(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(child: Text('Error: ${snap.error}'));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final catalog = snap.data ?? const <Product>[];
                final suggestions = _searchService.suggestQueries(
                  catalog,
                  _filters.query,
                );

                final results = _searchService.search(catalog, _filters);
                final showSuggestions = _filters.query.trim().length >= 2 &&
                    _searchFocus.hasFocus &&
                    results.isEmpty;

                if (showSuggestions && suggestions.isNotEmpty) {
                  return ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      Text(
                        'Suggestions',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white70 : Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...suggestions.map(
                        (s) => ListTile(
                          leading: const Icon(Icons.search_rounded, size: 20),
                          title: Text(s),
                          onTap: () {
                            _searchController.text = s;
                            _applyFilters(_filters.copyWith(query: s));
                            _searchFocus.unfocus();
                          },
                        ),
                      ),
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                      child: Text(
                        '${results.length} result${results.length == 1 ? '' : 's'}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppColors.darkSecondaryText
                              : AppColors.lightSecondaryText,
                        ),
                      ),
                    ),
                    Expanded(
                      child: results.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(32),
                                child: Text(
                                  _filters.query.trim().isEmpty &&
                                          !_filters.hasActiveFilters
                                      ? 'Type to search or apply filters'
                                      : 'No products match your search',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: isDark
                                        ? AppColors.darkSecondaryText
                                        : AppColors.lightSecondaryText,
                                  ),
                                ),
                              ),
                            )
                          : GridView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10,
                                childAspectRatio: 0.78,
                              ),
                              itemCount: results.length,
                              itemBuilder: (context, i) {
                                return ProductCard(
                                  product: results[i],
                                  index: i,
                                  isDarkMode: isDark,
                                  imageCacheWidth: imageCacheWidth,
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final SearchFilters filters;
  final VoidCallback onCategory;
  final VoidCallback onBrand;
  final VoidCallback onPrice;
  final VoidCallback onSort;
  final ValueChanged<bool> onInStock;
  final ValueChanged<bool> onOnSale;
  final VoidCallback onClear;

  const _FilterBar({
    required this.filters,
    required this.onCategory,
    required this.onBrand,
    required this.onPrice,
    required this.onSort,
    required this.onInStock,
    required this.onOnSale,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final priceLabel = () {
      if (filters.minPrice != null && filters.maxPrice != null) {
        return '${filters.minPrice!.round()}–${filters.maxPrice!.round()}';
      }
      if (filters.minPrice != null) return 'From ${filters.minPrice!.round()}';
      if (filters.maxPrice != null) return 'Up to ${filters.maxPrice!.round()}';
      return 'Price';
    }();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Row(
        children: [
          if (filters.hasActiveFilters || filters.query.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                avatar: const Icon(Icons.clear_all, size: 18),
                label: const Text('Clear'),
                onPressed: onClear,
              ),
            ),
          FilterChip(
            label: Text(filters.category),
            selected: filters.category != 'All',
            onSelected: (_) => onCategory(),
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: Text(
              filters.brandId.isEmpty
                  ? 'Brand'
                  : 'Brand ✓',
            ),
            selected: filters.brandId.isNotEmpty,
            onSelected: (_) => onBrand(),
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: Text(priceLabel),
            selected: filters.minPrice != null || filters.maxPrice != null,
            onSelected: (_) => onPrice(),
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: Text(filters.sort.label),
            selected: filters.sort != SearchSort.relevance,
            onSelected: (_) => onSort(),
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: const Text('In stock'),
            selected: filters.inStockOnly,
            onSelected: onInStock,
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: const Text('On sale'),
            selected: filters.onSaleOnly,
            onSelected: onOnSale,
          ),
        ],
      ),
    );
  }
}

class _PickerSheet extends StatelessWidget {
  final String title;
  final String selected;
  final List<String> optionValues;
  final List<String> optionLabels;

  const _PickerSheet({
    required this.title,
    required this.selected,
    required this.optionValues,
    required this.optionLabels,
  });

  @override
  Widget build(BuildContext context) {
    final values = optionValues;
    final labels = optionLabels;

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: labels.length,
              itemBuilder: (ctx, i) {
                final label = labels[i];
                final value = values[i];
                final isSelected = label == selected || value == selected;
                return ListTile(
                  title: Text(label),
                  trailing: isSelected
                      ? const Icon(Icons.check_rounded,
                          color: AppColors.accentBlue)
                      : null,
                  onTap: () => Navigator.pop(context, value),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
