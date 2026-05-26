import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/product.dart';
import 'firebase_service.dart';
import 'product_service.dart';

class WishlistService extends ChangeNotifier {
  final FirebaseService _firebase = FirebaseService();
  final ProductService _productService = ProductService();

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;
  Timer? _saveDebounce;

  List<String> _ids = [];

  /// Cached wishlist product stream — must be stable so `StreamBuilder` does not
  /// resubscribe on every rebuild (which caused empty UI until restart).
  String? _wishlistProductsStreamUid;
  Stream<List<Product>>? _wishlistProductsStream;

  String _cleanId(String value) => value.trim();

  /// Handles string ids, DocumentReferences, or `{ productId, id }` maps.
  List<String> _extractWishlistIds(List<dynamic> raw) {
    final out = <String>[];
    for (final e in raw) {
      if (e == null) continue;
      if (e is String) {
        final id = _cleanId(e);
        if (id.isNotEmpty) out.add(id);
        continue;
      }
      if (e is DocumentReference) {
        final id = _cleanId(e.id);
        if (id.isNotEmpty) out.add(id);
        continue;
      }
      if (e is Map) {
        final v = e['productId'] ?? e['id'] ?? e['product_id'];
        if (v != null) {
          final id = _cleanId(v.toString());
          if (id.isNotEmpty) out.add(id);
        }
        continue;
      }
      final id = _cleanId(e.toString());
      if (id.isNotEmpty) out.add(id);
    }
    return out;
  }

  List<String> get productIds => List.unmodifiable(_ids);
  int get count => _ids.length;

  WishlistService() {
    _firebase.authStateChanges.listen((user) {
      _sub?.cancel();
      _saveDebounce?.cancel();
      _ids = [];
      _wishlistProductsStream = null;
      _wishlistProductsStreamUid = null;
      notifyListeners();
      if (user == null) return;

      _sub = FirebaseFirestore.instance
          .collection('wishlists')
          .doc(user.uid)
          .snapshots()
          .listen(
        (snap) {
          if (snap.exists && snap.data() != null) {
            final data = snap.data()!;
            final rawIds = List<dynamic>.from(
              data['productIds'] ??
                  data['products'] ??
                  data['items'] ??
                  const [],
            );
            final remoteIds = _extractWishlistIds(rawIds);

            // While a debounced write is in flight, merge so a stale snapshot
            // does not wipe optimistic toggles (count stays correct).
            if (_saveDebounce?.isActive ?? false) {
              _ids = _mergeIdListsPreferRemote(remoteIds, _ids);
            } else {
              _ids = remoteIds;
            }
          } else {
            _ids = [];
          }
          notifyListeners();
        },
        onError: (Object e, StackTrace st) {
          if (kDebugMode) {
            debugPrint('WishlistService: wishlists snapshot error: $e');
          }
          notifyListeners();
        },
      );
    });
  }

  /// Remote order first; append any local-only ids not yet on the server.
  static List<String> _mergeIdListsPreferRemote(
    List<String> remote,
    List<String> local,
  ) {
    final seen = <String>{};
    final out = <String>[];
    for (final id in remote) {
      if (seen.add(id)) out.add(id);
    }
    for (final id in local) {
      if (seen.add(id)) out.add(id);
    }
    return out;
  }

  @override
  void dispose() {
    _saveDebounce?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  bool isWishlisted(String productId) => _ids.contains(productId);

  void _schedulePersistWishlist(String uid) {
    _saveDebounce?.cancel();
    final next = List<String>.from(_ids);

    _saveDebounce = Timer(const Duration(milliseconds: 320), () async {
      try {
        await FirebaseFirestore.instance.collection('wishlists').doc(uid).set({
          'productIds': next,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        // Re-sync from server on failure.
        try {
          final snap = await FirebaseFirestore.instance
              .collection('wishlists')
              .doc(uid)
              .get();
          if (snap.exists && snap.data() != null) {
            final rawIds = List<dynamic>.from(snap.data()!['productIds'] ?? const []);
            _ids = rawIds
                .map((e) => _cleanId(e.toString()))
                .where((e) => e.isNotEmpty)
                .toList(growable: false);
          }
          notifyListeners();
        } catch (_) {}
      }
    });
  }

  Future<void> toggle(String productId) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;

    final id = _cleanId(productId);
    if (id.isEmpty) return;

    if (_ids.contains(id)) {
      _ids = List<String>.from(_ids)..remove(id);
    } else {
      _ids = List<String>.from(_ids)..add(id);
    }
    notifyListeners();
    _schedulePersistWishlist(uid);
  }

  Future<void> remove(String productId) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    final id = _cleanId(productId);
    if (id.isEmpty) return;
    _ids = List<String>.from(_ids)..remove(id);
    notifyListeners();
    _schedulePersistWishlist(uid);
  }

  /// Single stable stream per signed-in user — do not create a new Stream on
  /// every widget rebuild.
  Stream<List<Product>> wishlistProductsStream() {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return Stream.value([]);

    if (_wishlistProductsStreamUid != uid || _wishlistProductsStream == null) {
      _wishlistProductsStreamUid = uid;
      _wishlistProductsStream = FirebaseFirestore.instance
          .collection('wishlists')
          .doc(uid)
          .snapshots()
          .asyncExpand((snap) async* {
        if (!snap.exists || snap.data() == null) {
          yield <Product>[];
          return;
        }
        final data = snap.data()!;
        final rawRemoteIds = List<dynamic>.from(
          data['productIds'] ??
              data['products'] ??
              data['items'] ??
              const [],
        );
        final remoteIds = _extractWishlistIds(rawRemoteIds);

        final ids = (_saveDebounce?.isActive ?? false)
            ? _mergeIdListsPreferRemote(remoteIds, _ids)
            : remoteIds;

        if (ids.isEmpty) {
          yield <Product>[];
          return;
        }
        // Unblock StreamBuilder from indefinite `waiting` while product docs load.
        yield <Product>[];
        try {
          yield await _productService.getProductsByIds(ids);
        } catch (e) {
          if (kDebugMode) {
            debugPrint('WishlistService: getProductsByIds failed: $e');
          }
          yield <Product>[];
        }
      });
    }
    return _wishlistProductsStream!;
  }
}
