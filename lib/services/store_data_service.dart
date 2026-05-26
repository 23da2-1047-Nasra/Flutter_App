import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/brand.dart';

/// Store categories and brand metadata in Firestore (`store_categories`, `brands`).
/// Seeds a canonical fashion catalog (fixed document IDs) when those products are missing.
class StoreDataService {
  final CollectionReference<Map<String, dynamic>> _categories =
      FirebaseFirestore.instance.collection('store_categories');
  final CollectionReference<Map<String, dynamic>> _brands =
      FirebaseFirestore.instance.collection('brands');

  Stream<List<Map<String, dynamic>>> categoriesStream() {
    return _categories
        .orderBy('sortOrder')
        .snapshots()
        .map((s) => s.docs.map((d) => {...d.data(), 'id': d.id}).toList());
  }

  String _normKey(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll('’', '\'')
        .replaceAll('‘', '\'')
        .replaceAll('\u00A0', ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  Brand _pickPreferredBrand(Brand a, Brand b) {
    if (b.productCount != a.productCount) {
      return b.productCount > a.productCount ? b : a;
    }
    if (b.featured != a.featured) {
      return b.featured ? b : a;
    }
    if (b.verified != a.verified) {
      return b.verified ? b : a;
    }
    return a;
  }

  List<Brand> _dedupeBrands(
    Iterable<Brand> brands, {
    bool uniqueByNameOnly = false,
  }) {
    final seen = <String, Brand>{};
    for (final item in brands) {
      if (item.name.trim().isEmpty) continue;
      final key = uniqueByNameOnly
          ? _normKey(item.name)
          : '${_normKey(item.category)}::${_normKey(item.name)}';
      final existing = seen[key];
      seen[key] = existing == null ? item : _pickPreferredBrand(existing, item);
    }
    final list = seen.values.toList();
    list.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return list;
  }

  /// Brands for a store tab: all brands deduped by name on "All", else per category.
  List<Brand> brandsForStoreTab(List<Brand> all, String categoryTab) {
    final filtered = categoryTab == 'All'
        ? all
        : all
            .where(
              (b) =>
                  _normKey(b.category) == _normKey(categoryTab),
            )
            .toList();
    return _dedupeBrands(
      filtered,
      uniqueByNameOnly: categoryTab == 'All',
    );
  }

  Stream<List<Brand>> featuredBrandsStream() {
    return _brands.where('featured', isEqualTo: true).snapshots().map(
          (s) => _dedupeBrands(
            s.docs.map((d) => Brand.fromFirestore(d.data(), d.id)),
          ),
        );
  }

  Stream<List<Brand>> brandsStream() {
    return _brands.snapshots().map(
          (s) => _dedupeBrands(
            s.docs.map((d) => Brand.fromFirestore(d.data(), d.id)),
          ),
        );
  }

  /// Idempotent seed / upsert for categories, brands, catalog products, and promo.
  Future<void> ensureSeedData() async {
    // Avoid re-running expensive seeding/backfills every time a user opens Store.
    final prefs = await SharedPreferences.getInstance();
    final lastSeed = prefs.getInt('seed_data_last_run_ms') ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    // Re-run at most once per day.
    if (lastSeed > 0 && (now - lastSeed) < const Duration(hours: 24).inMilliseconds) {
      // Still ensure the `subImageUrls` field exists (cheap-ish and user-visible).
      await ensureProductSubImageUrlsField(minInterval: const Duration(hours: 24));
      return;
    }

    final catSnap = await _categories.limit(1).get();
    if (catSnap.docs.isEmpty) {
      final batch = FirebaseFirestore.instance.batch();
      const defaults = [
        {'name': 'Women', 'sortOrder': 0},
        {'name': 'Men', 'sortOrder': 1},
        {'name': 'Accessories', 'sortOrder': 2},
        {'name': 'Footwear', 'sortOrder': 3},
        {'name': 'Bags', 'sortOrder': 4},
      ];
      for (final c in defaults) {
        final ref = _categories.doc();
        batch.set(ref, c);
      }
      await batch.commit();
    }

    await _upsertCanonicalBrands();
    await _upsertCanonicalCatalogProductsIfMissing();

    final promoSnap =
        await FirebaseFirestore.instance.collection('promo_coupons').limit(1).get();
    if (promoSnap.docs.isEmpty) {
      await FirebaseFirestore.instance.collection('promo_coupons').add({
        'title': 'Welcome 10%',
        'subtitle': 'On your first purchase',
        'percent': 10,
        'active': true,
        'code': 'WELCOME10',
      });
    }

    await _ensurePopularCategories();
    await _ensureRequiredPopularCategories();
    await _ensureSubcategories();
    await _ensurePromoBanners();
    await _backfillCategoryAndBannerMediaFields();
    await _backfillMissingProductSubcategories();
    await ensureProductSubImageUrlsField(minInterval: const Duration(hours: 24));

    await syncBrandProductCounts();

    await prefs.setInt('seed_data_last_run_ms', now);
  }

  /// Ensures every product has a `subImageUrls` array field.
  ///
  /// This creates a consistent "option in the database" like `imageUrl`,
  /// without requiring any admin UI. If you later add URLs, the Product Details
  /// page will automatically show them.
  ///
  /// Throttled via [minInterval] to avoid lag from scanning large collections.
  Future<void> ensureProductSubImageUrlsField({
    Duration minInterval = const Duration(hours: 24),
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    final last = prefs.getInt('sub_image_urls_backfill_last_run_ms') ?? 0;
    if (last > 0 && (now - last) < minInterval.inMilliseconds) return;

    final products = await FirebaseFirestore.instance.collection('products').get();
    if (products.docs.isEmpty) return;

    final batch = FirebaseFirestore.instance.batch();
    var writes = 0;
    for (final doc in products.docs) {
      final data = doc.data();

      // Always ensure the canonical field exists and is exactly 4 items long,
      // so Firebase Console shows 0..3 entries where you can paste URLs.
      final raw = data['subImageUrls'];

      List<String>? normalized;
      if (raw == null) {
        normalized = const ['', '', '', ''];
      } else if (raw is List) {
        final asStrings = raw
            .map((e) {
              if (e == null) return '';
              if (e is String) return e.trim();
              if (e is Map) {
                final url = e['url'] ?? e['imageUrl'] ?? e['downloadUrl'];
                return (url?.toString() ?? '').trim();
              }
              return e.toString().trim();
            })
            .toList(growable: true);
        if (asStrings.length > 4) {
          asStrings.removeRange(4, asStrings.length);
        }
        while (asStrings.length < 4) {
          asStrings.add('');
        }
        normalized = asStrings;
      } else {
        // Wrong type in Firestore (e.g. string/number) → replace with 4 slots.
        normalized = const ['', '', '', ''];
      }

      // Only write when needed to avoid extra reads/writes.
      bool needsWrite = false;
      if (raw == null) {
        needsWrite = true;
      } else if (raw is! List) {
        needsWrite = true;
      } else if (raw.length != 4) {
        needsWrite = true;
      } else {
        // raw is List with length 4; still check if any element differs after trim/coerce.
        for (var i = 0; i < 4; i++) {
          final v = raw[i];
          final s = v is String ? v.trim() : (v?.toString() ?? '').trim();
          if (s != normalized[i]) {
            needsWrite = true;
            break;
          }
        }
      }

      if (!needsWrite) continue;

      batch.set(doc.reference, {'subImageUrls': normalized}, SetOptions(merge: true));
      writes++;

      // Firestore batches cap at 500 writes.
      if (writes % 450 == 0) {
        await batch.commit();
      }
    }
    if (writes % 450 != 0) {
      await batch.commit();
    }

    await prefs.setInt('sub_image_urls_backfill_last_run_ms', now);
  }

  Future<void> _backfillCategoryAndBannerMediaFields() async {
    final db = FirebaseFirestore.instance;

    final categoriesSnap = await db.collection('popular_categories').get();
    for (final doc in categoriesSnap.docs) {
      final data = doc.data();
      final imageUrl = (data['imageUrl'] ?? '').toString();
      final mediaUrl = (data['mediaUrl'] ?? '').toString();
      final mediaType = (data['mediaType'] ?? '').toString();

      final patch = <String, dynamic>{};
      if (mediaType.trim().isEmpty) {
        patch['mediaType'] = 'image';
      }
      if (mediaUrl.trim().isEmpty && imageUrl.trim().isNotEmpty) {
        patch['mediaUrl'] = imageUrl;
      }
      if (patch.isNotEmpty) {
        await doc.reference.set(patch, SetOptions(merge: true));
      }
    }

    final bannersSnap = await db.collection('promo_banner').get();
    for (final doc in bannersSnap.docs) {
      final data = doc.data();
      final imageUrl = (data['imageUrl'] ?? '').toString();
      final mediaUrl = (data['mediaUrl'] ?? '').toString();
      final mediaType = (data['mediaType'] ?? '').toString();

      final patch = <String, dynamic>{};
      if (mediaType.trim().isEmpty) {
        patch['mediaType'] = 'image';
      }
      if (mediaUrl.trim().isEmpty && imageUrl.trim().isNotEmpty) {
        patch['mediaUrl'] = imageUrl;
      }
      if (patch.isNotEmpty) {
        await doc.reference.set(patch, SetOptions(merge: true));
      }
    }
  }

  Future<void> _ensurePopularCategories() async {
    final popularCategories =
        FirebaseFirestore.instance.collection('popular_categories');
    final snap = await popularCategories.limit(1).get();
    if (snap.docs.isNotEmpty) return;

    final batch = FirebaseFirestore.instance.batch();
    final defaults = <Map<String, dynamic>>[
      {
        'name': 'Women',
        'mediaType': 'image',
        'mediaUrl':
            'https://cdn-icons-png.flaticon.com/512/867/867338.png',
        'imageUrl':
            'https://cdn-icons-png.flaticon.com/512/867/867338.png',
        'order': 1,
        'enabled': true,
      },
      {
        'name': 'Men',
        'mediaType': 'image',
        'mediaUrl':
            'https://cdn-icons-png.flaticon.com/512/2922/2922506.png',
        'imageUrl':
            'https://cdn-icons-png.flaticon.com/512/2922/2922506.png',
        'order': 2,
        'enabled': true,
      },
      {
        'name': 'Accessories',
        'mediaType': 'image',
        'mediaUrl':
            'https://cdn-icons-png.flaticon.com/512/1146/1146869.png',
        'imageUrl':
            'https://cdn-icons-png.flaticon.com/512/1146/1146869.png',
        'order': 3,
        'enabled': true,
      },
      {
        'name': 'Footwear',
        'mediaType': 'image',
        'mediaUrl':
            'https://cdn-icons-png.flaticon.com/512/2589/2589795.png',
        'imageUrl':
            'https://cdn-icons-png.flaticon.com/512/2589/2589795.png',
        'order': 4,
        'enabled': true,
      },
      {
        'name': 'Kids',
        'mediaType': 'image',
        'mediaUrl':
            'https://cdn-icons-png.flaticon.com/512/1864/1864593.png',
        'imageUrl':
            'https://cdn-icons-png.flaticon.com/512/1864/1864593.png',
        'order': 5,
        'enabled': true,
      },
    ];

    for (final category in defaults) {
      batch.set(popularCategories.doc(), category);
    }
    await batch.commit();
  }

  Future<void> _ensurePromoBanners() async {
    final promoBanners = FirebaseFirestore.instance.collection('promo_banner');
    final snap = await promoBanners.limit(1).get();
    if (snap.docs.isNotEmpty) return;

    final batch = FirebaseFirestore.instance.batch();
    final defaults = <Map<String, dynamic>>[
      {
        'title': 'Man Fashion',
        'subtitle': 'Release Now.',
        'mediaType': 'image',
        'mediaUrl':
            'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=1200&q=80',
        'imageUrl':
            'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=1200&q=80',
        'order': 1,
        'enabled': true,
      },
      {
        'title': 'Just For You',
        'subtitle': '30% OFF',
        'mediaType': 'image',
        'mediaUrl':
            'https://images.unsplash.com/photo-1445205170230-053b83016050?w=1200&q=80',
        'imageUrl':
            'https://images.unsplash.com/photo-1445205170230-053b83016050?w=1200&q=80',
        'order': 2,
        'enabled': true,
      },
      {
        'title': 'High Fashion',
        'subtitle': '20% OFF',
        'mediaType': 'image',
        'mediaUrl':
            'https://images.unsplash.com/photo-1529139574466-a303027c1d8b?w=1200&q=80',
        'imageUrl':
            'https://images.unsplash.com/photo-1529139574466-a303027c1d8b?w=1200&q=80',
        'order': 3,
        'enabled': true,
      },
    ];

    for (final banner in defaults) {
      batch.set(promoBanners.doc(), banner);
    }
    await batch.commit();
  }

  Future<void> _ensureRequiredPopularCategories() async {
    final ref = FirebaseFirestore.instance.collection('popular_categories');
    final required = <Map<String, dynamic>>[
      {
        'name': 'Footwear',
        'mediaType': 'image',
        'mediaUrl': 'https://cdn-icons-png.flaticon.com/512/2589/2589795.png',
        'imageUrl': 'https://cdn-icons-png.flaticon.com/512/2589/2589795.png',
        'enabled': true,
      },
      {
        'name': 'Men',
        'mediaType': 'image',
        'mediaUrl': 'https://cdn-icons-png.flaticon.com/512/2922/2922506.png',
        'imageUrl': 'https://cdn-icons-png.flaticon.com/512/2922/2922506.png',
        'enabled': true,
      },
      {
        'name': 'Women',
        'mediaType': 'image',
        'mediaUrl': 'https://cdn-icons-png.flaticon.com/512/867/867338.png',
        'imageUrl': 'https://cdn-icons-png.flaticon.com/512/867/867338.png',
        'enabled': true,
      },
      {
        'name': 'Accessories',
        'mediaType': 'image',
        'mediaUrl': 'https://cdn-icons-png.flaticon.com/512/1146/1146869.png',
        'imageUrl': 'https://cdn-icons-png.flaticon.com/512/1146/1146869.png',
        'enabled': true,
      },
      {
        'name': 'Kids',
        'mediaType': 'image',
        'mediaUrl': 'https://cdn-icons-png.flaticon.com/512/1864/1864593.png',
        'imageUrl': 'https://cdn-icons-png.flaticon.com/512/1864/1864593.png',
        'enabled': true,
      },
    ];

    final existing = await ref.get();
    final names = existing.docs
        .map((d) => (d.data()['name'] ?? '').toString().trim().toLowerCase())
        .toSet();

    final batch = FirebaseFirestore.instance.batch();
    var order = existing.docs.length + 1;
    for (final row in required) {
      final key = (row['name'] ?? '').toString().trim().toLowerCase();
      if (key.isEmpty || names.contains(key)) continue;
      batch.set(ref.doc(), {...row, 'order': order++});
    }
    if (order > existing.docs.length + 1) {
      await batch.commit();
    }
  }

  Future<void> _ensureSubcategories() async {
    final ref = FirebaseFirestore.instance.collection('subcategories');
    final defaults = <Map<String, dynamic>>[
      {'parentCategory': 'Footwear', 'name': 'Boys\' Footwear', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/2589/2589795.png', 'order': 1, 'enabled': true},
      {'parentCategory': 'Footwear', 'name': 'Girls\' Footwear', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/2331/2331970.png', 'order': 2, 'enabled': true},
      {'parentCategory': 'Men', 'name': 'T-Shirts', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/892/892458.png', 'order': 1, 'enabled': true},
      {'parentCategory': 'Men', 'name': 'Shirts', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/2965/2965567.png', 'order': 2, 'enabled': true},
      {'parentCategory': 'Men', 'name': 'Jackets', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/5988/5988793.png', 'order': 3, 'enabled': true},
      {'parentCategory': 'Men', 'name': 'Trousers', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/3659/3659898.png', 'order': 4, 'enabled': true},
      {'parentCategory': 'Men', 'name': 'Shorts', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/892/892437.png', 'order': 5, 'enabled': true},
      {'parentCategory': 'Women', 'name': 'T-Shirts', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/892/892458.png', 'order': 1, 'enabled': true},
      {'parentCategory': 'Women', 'name': 'Crop Tops', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/2329/2329865.png', 'order': 2, 'enabled': true},
      {'parentCategory': 'Women', 'name': 'Shirts', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/2965/2965567.png', 'order': 3, 'enabled': true},
      {'parentCategory': 'Women', 'name': 'Mini Dresses', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/4341/4341807.png', 'order': 4, 'enabled': true},
      {'parentCategory': 'Women', 'name': 'Party Dresses', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/3014/3014092.png', 'order': 5, 'enabled': true},
      {'parentCategory': 'Women', 'name': 'Jeans', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/2583/2583300.png', 'order': 6, 'enabled': true},
      {'parentCategory': 'Women', 'name': 'Leggings', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/3659/3659898.png', 'order': 7, 'enabled': true},
      {'parentCategory': 'Women', 'name': 'Skirts', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/2503/2503381.png', 'order': 8, 'enabled': true},
      {'parentCategory': 'Accessories', 'name': 'Bags', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/2331/2331966.png', 'order': 1, 'enabled': true},
      {'parentCategory': 'Accessories', 'name': 'Jewelry', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/2942/2942829.png', 'order': 2, 'enabled': true},
      {'parentCategory': 'Accessories', 'name': 'Wearables', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/2838/2838838.png', 'order': 3, 'enabled': true},
      {'parentCategory': 'Kids', 'name': 'T-Shirts', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/892/892458.png', 'order': 1, 'enabled': true},
      {'parentCategory': 'Kids', 'name': 'Shorts', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/892/892437.png', 'order': 2, 'enabled': true},
      {'parentCategory': 'Kids', 'name': 'Shirts', 'logoUrl': 'https://cdn-icons-png.flaticon.com/512/2965/2965567.png', 'order': 3, 'enabled': true},
    ];

    final existing = await ref.get();
    final keys = existing.docs
        .map((d) {
          final data = d.data();
          final parent = (data['parentCategory'] ?? '').toString().trim().toLowerCase();
          final name = (data['name'] ?? '').toString().trim().toLowerCase();
          return '$parent::$name';
        })
        .toSet();

    final batch = FirebaseFirestore.instance.batch();
    var adds = 0;
    for (final row in defaults) {
      final parent = (row['parentCategory'] ?? '').toString().trim().toLowerCase();
      final name = (row['name'] ?? '').toString().trim().toLowerCase();
      final key = '$parent::$name';
      if (keys.contains(key)) continue;
      batch.set(ref.doc(), row);
      adds++;
    }
    if (adds > 0) {
      await batch.commit();
    }
  }

  Future<void> _backfillMissingProductSubcategories() async {
    final products = await FirebaseFirestore.instance.collection('products').get();
    final batch = FirebaseFirestore.instance.batch();
    var updates = 0;
    for (final doc in products.docs) {
      final data = doc.data();
      final current = (data['subcategory'] ?? '').toString().trim();
      if (current.isNotEmpty) continue;
      final category = (data['category'] ?? '').toString().trim();
      if (category.isEmpty) continue;

      String inferred;
      switch (category) {
        case 'Footwear':
          inferred = 'Boys\' Footwear';
          break;
        case 'Men':
          inferred = 'T-Shirts';
          break;
        case 'Women':
          inferred = 'T-Shirts';
          break;
        case 'Accessories':
          inferred = 'Bags';
          break;
        case 'Kids':
          inferred = 'T-Shirts';
          break;
        default:
          inferred = '';
      }
      if (inferred.isEmpty) continue;
      batch.set(doc.reference, {'subcategory': inferred}, SetOptions(merge: true));
      updates++;
    }

    if (updates > 0) {
      await batch.commit();
    }
  }

  /// Recomputes [Brand.productCount] from the `products` collection.
  Future<void> syncBrandProductCounts() async {
    final prodSnap = await FirebaseFirestore.instance.collection('products').get();
    final byBrand = <String, int>{};
    for (final d in prodSnap.docs) {
      final id = d.data()['brandId']?.toString() ?? '';
      if (id.isEmpty) continue;
      byBrand[id] = (byBrand[id] ?? 0) + 1;
    }
    if (byBrand.isEmpty) return;

    final batch = FirebaseFirestore.instance.batch();
    for (final e in byBrand.entries) {
      batch.set(
        _brands.doc(e.key),
        {'productCount': e.value},
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }

  Future<void> _upsertCanonicalBrands() async {
    final batch = FirebaseFirestore.instance.batch();
    void put(String id, Map<String, dynamic> data) {
      batch.set(_brands.doc(id), data, SetOptions(merge: true));
    }

    put('brand_nike', {
      'name': 'Nike',
      'logoUrl':
          'https://upload.wikimedia.org/wikipedia/commons/thumb/a/a6/Logo_NIKE.svg/320px-Logo_NIKE.svg.png',
      'verified': true,
      'featured': true,
      'category': 'Footwear',
      'productCount': 0,
    });
    put('brand_adidas', {
      'name': 'Adidas',
      'logoUrl':
          'https://upload.wikimedia.org/wikipedia/commons/thumb/2/20/Adidas_Logo.svg/320px-Adidas_Logo.svg.png',
      'verified': true,
      'featured': true,
      'category': 'Footwear',
      'productCount': 0,
    });
    put('brand_lumiere_atelier', {
      'name': 'Lumière Atelier',
      'logoUrl': '',
      'verified': true,
      'featured': true,
      'category': 'Women',
      'productCount': 0,
    });
    put('brand_north_thread', {
      'name': 'North & Thread',
      'logoUrl': '',
      'verified': true,
      'featured': true,
      'category': 'Men',
      'productCount': 0,
    });
    put('brand_velvet_lane', {
      'name': 'Velvet Lane',
      'logoUrl': '',
      'verified': true,
      'featured': true,
      'category': 'Accessories',
      'productCount': 0,
    });
    put('brand_stride_studio', {
      'name': 'Stride Studio',
      'logoUrl': '',
      'verified': true,
      'featured': true,
      'category': 'Footwear',
      'productCount': 0,
    });

    await batch.commit();
  }

  Future<void> _upsertCanonicalCatalogProductsIfMissing() async {
    final products = FirebaseFirestore.instance.collection('products');
    final ts = Timestamp.now();

    Map<String, Object?> row(
      Map<String, Object?> base,
    ) {
      return {
        ...base,
        'createdAt': ts,
        'updatedAt': ts,
      };
    }

    final catalog = <String, Map<String, Object?>>{
      'catalog_nike_01': row({
        'name': 'Nike Air Jordan 19 Blue',
        'description': 'Heritage basketball silhouette with premium materials.',
        'price': 200.0,
        'compareAtPrice': 400.0,
        'discountPercent': 50,
        'imageUrl':
            'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=800&q=80',
        'category': 'Footwear',
        'stock': 40,
        'tags': ['sneakers', 'basketball', 'featured'],
        'brandId': 'brand_nike',
        'brandName': 'Nike',
        'brandVerified': true,
        'recommended': true,
      }),
      'catalog_nike_02': row({
        'name': 'Nike Air Max Pulse',
        'description': 'Responsive cushioning for daily miles.',
        'price': 122.6,
        'priceMax': 334.0,
        'discountPercent': 14,
        'imageUrl':
            'https://images.unsplash.com/photo-1606107557195-0f29fc4a3b4b?w=800&q=80',
        'category': 'Footwear',
        'stock': 55,
        'tags': ['running', 'air'],
        'brandId': 'brand_nike',
        'brandName': 'Nike',
        'brandVerified': true,
        'recommended': true,
      }),
      'catalog_nike_03': row({
        'name': 'Nike Dunk Low Retro',
        'description': 'Classic court style, modern comfort.',
        'price': 115.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1595950653106-6c9ebd614d3a?w=800&q=80',
        'category': 'Footwear',
        'stock': 60,
        'tags': ['skate', 'street'],
        'brandId': 'brand_nike',
        'brandName': 'Nike',
        'brandVerified': true,
      }),
      'catalog_nike_04': row({
        'name': 'Nike Zoom Fly 5',
        'description': 'Lightweight racer with carbon feel.',
        'price': 160.0,
        'compareAtPrice': 190.0,
        'discountPercent': 16,
        'imageUrl':
            'https://images.unsplash.com/photo-1608231387042-66d1773070a5?w=800&q=80',
        'category': 'Footwear',
        'stock': 35,
        'tags': ['running'],
        'brandId': 'brand_nike',
        'brandName': 'Nike',
        'brandVerified': true,
      }),
      'catalog_nike_05': row({
        'name': 'Nike Blazer Mid \'77',
        'description': 'Vintage hoops look with suede overlays.',
        'price': 105.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1551107696-a4b0c5a0d9a2?w=800&q=80',
        'category': 'Footwear',
        'stock': 48,
        'tags': ['lifestyle'],
        'brandId': 'brand_nike',
        'brandName': 'Nike',
        'brandVerified': true,
      }),
      'catalog_nike_06': row({
        'name': 'Nike Pegasus Trail',
        'description': 'Grip and stability for off-road miles.',
        'price': 140.0,
        'priceMax': 155.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1515955656352-a1fa3ffcd111?w=800&q=80',
        'category': 'Footwear',
        'stock': 30,
        'tags': ['trail'],
        'brandId': 'brand_nike',
        'brandName': 'Nike',
        'brandVerified': true,
      }),
      'catalog_nike_07': row({
        'name': 'Nike Metcon 9',
        'description': 'Stable base for lifting and HIIT.',
        'price': 150.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1579338559191-a2d00133fcb8?w=800&q=80',
        'category': 'Footwear',
        'stock': 28,
        'tags': ['training'],
        'brandId': 'brand_nike',
        'brandName': 'Nike',
        'brandVerified': true,
      }),
      'catalog_nike_08': row({
        'name': 'Nike Court Vision Low',
        'description': 'Everyday leather sneaker.',
        'price': 85.0,
        'discountPercent': 78,
        'compareAtPrice': 386.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1460353581641-37baddab0fa2?w=800&q=80',
        'category': 'Footwear',
        'stock': 70,
        'tags': ['casual'],
        'brandId': 'brand_nike',
        'brandName': 'Nike',
        'brandVerified': true,
        'recommended': true,
      }),
      'catalog_adidas_01': row({
        'name': 'Adidas Ultraboost Light',
        'description': 'Energy return for long runs.',
        'price': 190.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1587563871167-4ee293e7702d?w=800&q=80',
        'category': 'Footwear',
        'stock': 42,
        'tags': ['running'],
        'brandId': 'brand_adidas',
        'brandName': 'Adidas',
        'brandVerified': true,
        'recommended': true,
      }),
      'catalog_adidas_02': row({
        'name': 'Adidas Samba OG',
        'description': 'Indoor classic turned street icon.',
        'price': 100.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1617606002806-94e279c22567?w=800&q=80',
        'category': 'Footwear',
        'stock': 65,
        'tags': ['lifestyle'],
        'brandId': 'brand_adidas',
        'brandName': 'Adidas',
        'brandVerified': true,
      }),
      'catalog_adidas_03': row({
        'name': 'Adidas Gazelle',
        'description': 'Suede low-profile trainer.',
        'price': 95.0,
        'compareAtPrice': 120.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1525966222134-fcf99b8ae764?w=800&q=80',
        'category': 'Footwear',
        'stock': 50,
        'tags': ['retro'],
        'brandId': 'brand_adidas',
        'brandName': 'Adidas',
        'brandVerified': true,
      }),
      'catalog_adidas_04': row({
        'name': 'Adidas Stan Smith',
        'description': 'Crisp leather tennis heritage.',
        'price': 110.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1560769629-975ec94e6a86?w=800&q=80',
        'category': 'Footwear',
        'stock': 80,
        'tags': ['classic'],
        'brandId': 'brand_adidas',
        'brandName': 'Adidas',
        'brandVerified': true,
      }),
      'catalog_adidas_05': row({
        'name': 'Adidas Terrex Swift',
        'description': 'Hiking traction and support.',
        'price': 135.0,
        'priceMax': 148.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1605348532760-6753d2c43329?w=800&q=80',
        'category': 'Footwear',
        'stock': 25,
        'tags': ['outdoor'],
        'brandId': 'brand_adidas',
        'brandName': 'Adidas',
        'brandVerified': true,
      }),
      'catalog_adidas_06': row({
        'name': 'Adidas Adizero SL',
        'description': 'Fast training days, light upper.',
        'price': 125.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1595950653106-6c9ebd614d3a?w=800&q=80',
        'category': 'Footwear',
        'stock': 38,
        'tags': ['speed'],
        'brandId': 'brand_adidas',
        'brandName': 'Adidas',
        'brandVerified': true,
      }),
      'catalog_lumiere_01': row({
        'name': 'Oversized Linen Blazer',
        'description': 'Breathable linen blend with relaxed shoulders.',
        'price': 148.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1591047139829-d91aecb6caea?w=800&q=80',
        'category': 'Women',
        'stock': 24,
        'tags': ['tailoring', 'linen'],
        'brandId': 'brand_lumiere_atelier',
        'brandName': 'Lumière Atelier',
        'brandVerified': true,
        'recommended': true,
      }),
      'catalog_lumiere_02': row({
        'name': 'Silk Slip Dress',
        'description': 'Minimal midi dress with a soft drape.',
        'price': 189.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1595777457583-95e059d581b8?w=800&q=80',
        'category': 'Women',
        'stock': 18,
        'tags': ['evening', 'silk'],
        'brandId': 'brand_lumiere_atelier',
        'brandName': 'Lumière Atelier',
        'brandVerified': true,
      }),
      'catalog_lumiere_03': row({
        'name': 'Cashmere Wrap Coat',
        'description': 'Soft wrap silhouette for cold days.',
        'price': 268.0,
        'compareAtPrice': 320.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1539533018447-63fcce2678e3?w=800&q=80',
        'category': 'Women',
        'stock': 15,
        'tags': ['outerwear'],
        'brandId': 'brand_lumiere_atelier',
        'brandName': 'Lumière Atelier',
        'brandVerified': true,
      }),
      'catalog_north_01': row({
        'name': 'Merino Crew Knit',
        'description': 'Fine-gauge merino for year-round layering.',
        'price': 98.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1434389677669-e08b4cac3105?w=800&q=80',
        'category': 'Men',
        'stock': 44,
        'tags': ['knit', 'layering'],
        'brandId': 'brand_north_thread',
        'brandName': 'North & Thread',
        'brandVerified': true,
        'recommended': true,
      }),
      'catalog_north_02': row({
        'name': 'Tailored Wool Coat',
        'description': 'Double-faced wool in a clean, modern cut.',
        'price': 320.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=800&q=80',
        'category': 'Men',
        'stock': 12,
        'tags': ['outerwear', 'wool'],
        'brandId': 'brand_north_thread',
        'brandName': 'North & Thread',
        'brandVerified': true,
      }),
      'catalog_north_03': row({
        'name': 'Selvedge Denim Jean',
        'description': 'Rigid denim that breaks in beautifully.',
        'price': 128.0,
        'priceMax': 145.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1473966968600-fa801b869a1a?w=800&q=80',
        'category': 'Men',
        'stock': 36,
        'tags': ['denim'],
        'brandId': 'brand_north_thread',
        'brandName': 'North & Thread',
        'brandVerified': true,
      }),
      'catalog_velvet_01': row({
        'name': 'Gold Signet Ring',
        'description': 'Polished brass with matte inner band.',
        'price': 72.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1617038260897-41a1f14a8ca0?w=800&q=80',
        'category': 'Accessories',
        'stock': 90,
        'tags': ['jewelry', 'gift'],
        'brandId': 'brand_velvet_lane',
        'brandName': 'Velvet Lane',
        'brandVerified': true,
        'recommended': true,
      }),
      'catalog_velvet_02': row({
        'name': 'Cat-Eye Sunglasses',
        'description': 'UV400 lenses in acetate frames.',
        'price': 118.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1511499767150-a48a237f0083?w=800&q=80',
        'category': 'Accessories',
        'stock': 55,
        'tags': ['eyewear', 'summer'],
        'brandId': 'brand_velvet_lane',
        'brandName': 'Velvet Lane',
        'brandVerified': true,
      }),
      'catalog_velvet_03': row({
        'name': 'Silk Twilly Scarf',
        'description': 'Narrow scarf for bag or neck.',
        'price': 48.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1584917865442-de89df76afd3?w=800&q=80',
        'category': 'Accessories',
        'stock': 100,
        'tags': ['silk'],
        'brandId': 'brand_velvet_lane',
        'brandName': 'Velvet Lane',
        'brandVerified': true,
      }),
      'catalog_stride_01': row({
        'name': 'Leather Low Sneaker',
        'description': 'Cushioned insole, tonal stitching.',
        'price': 165.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1549298916-b41d501d3772?w=800&q=80',
        'category': 'Footwear',
        'stock': 40,
        'tags': ['sneakers', 'leather'],
        'brandId': 'brand_stride_studio',
        'brandName': 'Stride Studio',
        'brandVerified': true,
      }),
      'catalog_stride_02': row({
        'name': 'Suede Chelsea Boot',
        'description': 'Pull-on boot with stacked heel.',
        'price': 210.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1608256246200-53e635b5b65f?w=800&q=80',
        'category': 'Footwear',
        'stock': 22,
        'tags': ['boots', 'suede'],
        'brandId': 'brand_stride_studio',
        'brandName': 'Stride Studio',
        'brandVerified': true,
      }),
      'catalog_bag_01': row({
        'name': 'Leather Tote',
        'description': 'Structured Italian leather with interior pocket.',
        'price': 265.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1590874103328-eac38a683ce7?w=800&q=80',
        'category': 'Bags',
        'stock': 20,
        'tags': ['leather', 'work'],
        'brandId': 'brand_velvet_lane',
        'brandName': 'Velvet Lane',
        'brandVerified': true,
        'recommended': true,
      }),
      'catalog_bag_02': row({
        'name': 'Minimal Crossbody',
        'description': 'Compact bag with adjustable strap.',
        'price': 142.0,
        'imageUrl':
            'https://images.unsplash.com/photo-1548036328-c9fa89d128fa?w=800&q=80',
        'category': 'Bags',
        'stock': 33,
        'tags': ['minimal', 'travel'],
        'brandId': 'brand_velvet_lane',
        'brandName': 'Velvet Lane',
        'brandVerified': true,
      }),
    };

    for (final e in catalog.entries) {
      final ref = products.doc(e.key);
      final snap = await ref.get();
      if (!snap.exists) {
        await ref.set(e.value);
      }
    }
  }
}
