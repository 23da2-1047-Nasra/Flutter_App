import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import '../models/cart_item.dart';
import '../models/order.dart';
import 'firebase_service.dart';
import '../utils/agent_debug_log.dart';

class CartService extends ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
  final CollectionReference _cartCollection = 
      FirebaseFirestore.instance.collection('cart');
  final CollectionReference _ordersCollection = 
      FirebaseFirestore.instance.collection('orders');

  List<CartItem> _items = [];
  bool _isLoading = false;
  Timer? _saveDebounce;

  String? _userOrdersStreamUid;
  Stream<List<Order>>? _userOrdersStream;

  CartService() {
    // Keep cart in sync with the currently authenticated user.
    _firebaseService.authStateChanges.listen((user) async {
      if (user == null) {
        _items = [];
        _isLoading = false;
        _userOrdersStream = null;
        _userOrdersStreamUid = null;
        notifyListeners();
        return;
      }
      await loadCart(quiet: true);
    });
  }

  List<CartItem> get items => _items;
  bool get isLoading => _isLoading;
  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);
  double get totalAmount => _items.fold(0.0, (sum, item) => sum + item.totalPrice);

  @override
  void dispose() {
    _saveDebounce?.cancel();
    super.dispose();
  }

  Future<void> loadCart({bool quiet = false}) async {
    // #region agent log
    agentDebugLog(
      location: 'cart_service.dart:loadCart',
      message: 'loadCart start',
      hypothesisId: 'C1',
      data: {
        'quiet': quiet,
        'localItems': _items.length,
        'localItemCount': itemCount,
      },
    );
    // #endregion

    // If the user edits the cart while we are loading (e.g. immediately after
    // app open), we must not overwrite their local changes when Firestore
    // finally returns.
    final localQtyAtStart = _items.fold<Map<String, int>>(
      <String, int>{},
      (map, item) {
        map[item.productId] = item.quantity;
        return map;
      },
    );

    if (!quiet) {
      _isLoading = true;
      notifyListeners();
    }

    try {
      String? userId = _firebaseService.currentUser?.uid;
      if (userId == null) {
        // #region agent log
        agentDebugLog(
          location: 'cart_service.dart:loadCart',
          message: 'no user -> empty cart',
          hypothesisId: 'C2',
          data: {},
        );
        // #endregion
        _items = [];
        notifyListeners();
        return;
      }

      DocumentSnapshot cartDoc = await _cartCollection.doc(userId).get();
      final remoteItems = <CartItem>[];
      if (cartDoc.exists) {
        final raw = cartDoc.data();
        final rawMap = raw is Map ? Map<String, dynamic>.from(raw as Map) : null;
        final rawItems = rawMap == null ? null : rawMap['items'];

        // #region agent log
        agentDebugLog(
          location: 'cart_service.dart:loadCart',
          message: 'cartDoc loaded',
          hypothesisId: 'C3',
          data: {
            'uid': userId,
            'docExists': cartDoc.exists,
            'rawType': raw == null ? 'null' : raw.runtimeType.toString(),
            'itemsType': rawItems == null ? 'null' : rawItems.runtimeType.toString(),
          },
        );
        // #endregion

        // Accept multiple storage shapes to avoid "empty cart" when the
        // Firestore document structure differs slightly (list vs map).
        if (rawItems is List) {
          for (final item in rawItems) {
            if (item is Map) {
              remoteItems.add(
                CartItem.fromFirestore(
                  Map<String, dynamic>.from(item as Map<dynamic, dynamic>),
                ),
              );
            }
          }
        } else if (rawItems is Map) {
          // Map keyed by productId or arbitrary keys.
          for (final entry in rawItems.entries) {
            final v = entry.value;
            if (v is Map) {
              remoteItems.add(
                CartItem.fromFirestore(
                  Map<String, dynamic>.from(v as Map<dynamic, dynamic>),
                ),
              );
            }
          }
        }
      }

      // Merge remote cart with any local changes that might have happened
      // while Firestore was loading.
      final remoteById = <String, CartItem>{
        for (final item in remoteItems) item.productId: item,
      };
      final currentById = <String, CartItem>{
        for (final item in _items) item.productId: item,
      };

      final ids = <String>{}
        ..addAll(remoteById.keys)
        ..addAll(currentById.keys);

      final merged = <CartItem>[];
      for (final id in ids) {
        final remoteQty = remoteById[id]?.quantity ?? 0;
        final localQty = localQtyAtStart[id] ?? 0;
        final currentQty = currentById[id]?.quantity ?? 0;
        final delta = currentQty - localQty;

        final finalQty = remoteQty + delta;
        if (finalQty <= 0) continue;

        final base = remoteById[id] ?? currentById[id];
        if (base == null) continue;
        merged.add(base.copyWith(quantity: finalQty));
      }

      _items = merged;

      // #region agent log
      agentDebugLog(
        location: 'cart_service.dart:loadCart',
        message: 'loadCart done',
        hypothesisId: 'C4',
        data: {
          'mergedItems': _items.length,
          'mergedItemCount': itemCount,
        },
      );
      // #endregion
    } catch (e) {
      print('Error loading cart: $e');
      // #region agent log
      agentDebugLog(
        location: 'cart_service.dart:loadCart',
        message: 'loadCart exception',
        hypothesisId: 'C5',
        data: {'err': e.toString()},
      );
      // #endregion
      // Don't wipe local state on transient failures; just keep whatever the
      // user already has in memory.
    } finally {
      if (!quiet) {
        _isLoading = false;
      }
    }
    notifyListeners();
  }

  void _schedulePersistCart() {
    final userId = _firebaseService.currentUser?.uid;
    if (userId == null) return;
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 320), () async {
      try {
        await _persistCartNow(userId);
      } catch (e) {
        print('Error syncing cart: $e');
        await loadCart(quiet: true);
      }
    });
  }

  Future<void> _persistCartNow(String userId) async {
    await _cartCollection.doc(userId).set(
      {
        'items': _items.map((item) => item.toFirestore()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> addToCart(CartItem item) async {
    try {
      String? userId = _firebaseService.currentUser?.uid;
      if (userId == null) return;

      int existingIndex = _items.indexWhere((i) => i.productId == item.productId);
      
      if (existingIndex != -1) {
        _items[existingIndex].quantity += item.quantity;
      } else {
        _items.add(item);
      }

      notifyListeners();
      _schedulePersistCart();
    } catch (e) {
      print('Error adding to cart: $e');
    }
  }

  Future<void> updateQuantity(String productId, int quantity) async {
    try {
      String? userId = _firebaseService.currentUser?.uid;
      if (userId == null) return;

      if (quantity <= 0) {
        removeFromCart(productId);
        return;
      }

      int index = _items.indexWhere((item) => item.productId == productId);
      if (index != -1) {
        _items[index].quantity = quantity;
        notifyListeners();
        _schedulePersistCart();
      }
    } catch (e) {
      print('Error updating quantity: $e');
    }
  }

  Future<void> removeFromCart(String productId) async {
    try {
      String? userId = _firebaseService.currentUser?.uid;
      if (userId == null) return;

      _items.removeWhere((item) => item.productId == productId);
      notifyListeners();
      _schedulePersistCart();
    } catch (e) {
      print('Error removing from cart: $e');
    }
  }

  Future<void> clearCart() async {
    try {
      String? userId = _firebaseService.currentUser?.uid;
      if (userId == null) return;

      _saveDebounce?.cancel();
      _items = [];
      await _cartCollection.doc(userId).delete();
      notifyListeners();
    } catch (e) {
      print('Error clearing cart: $e');
    }
  }

  Future<String> checkout(
    String shippingAddress, {
    String paymentMethod = 'cash_on_delivery',
    double shippingFee = 5.0,
    double taxRate = 0.10,
    String? promoCode,
    double subtotalDiscountRate = 0,
  }) async {
    try {
      _saveDebounce?.cancel();
      String? userId = _firebaseService.currentUser?.uid;
      if (userId == null) throw Exception('User not logged in');

      if (_items.isEmpty) throw Exception('Cart is empty');

      await _persistCartNow(userId);

      final rate = subtotalDiscountRate.clamp(0.0, 1.0);
      final subtotal = double.parse(
        (totalAmount * (1 - rate)).toStringAsFixed(2),
      );
      final tax =
          double.parse((subtotal * taxRate).toStringAsFixed(2));
      final grandTotal =
          double.parse((subtotal + shippingFee + tax).toStringAsFixed(2));

      final now = DateTime.now();
      final displayId =
          'CWT${(1000 + Random().nextInt(9000)).toString().padLeft(4, '0')}';
      Order order = Order(
        id: now.millisecondsSinceEpoch.toString(),
        userId: userId,
        items: List.from(_items),
        totalAmount: grandTotal,
        status: 'processing',
        shippingAddress: shippingAddress,
        createdAt: now,
        displayOrderId: displayId,
        statusDate: now,
        shippingDate: now.add(const Duration(days: 7)),
        subtotal: subtotal,
        shippingFee: shippingFee,
        taxAmount: tax,
        paymentMethod: paymentMethod,
        promoCode: promoCode ?? '',
      );

      await _ordersCollection.doc(order.id).set(order.toFirestore());

      final userOrdersRef = FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('orders');
      await userOrdersRef.doc(order.id).set(order.toFirestore());

      await clearCart();

      return order.id;
    } catch (e) {
      print('Error during checkout: $e');
      rethrow;
    }
  }

  Future<Order?> getOrderById(String orderId) async {
    if (orderId.isEmpty) return null;
    try {
      final doc = await _ordersCollection.doc(orderId).get();
      if (!doc.exists || doc.data() == null) return null;
      final data = Map<String, dynamic>.from(doc.data() as Map);
      return Order.fromFirestore(data, doc.id);
    } catch (e) {
      print('Error loading order: $e');
      return null;
    }
  }

  /// Merges `users/{uid}/orders` with top-level `orders` where `userId` matches,
  /// deduped by document id. Cached per user so `StreamBuilder` does not open a
  /// new listener on every rebuild.
  Stream<List<Order>> getUserOrders() {
    final userId = _firebaseService.currentUser?.uid;
    if (userId == null) {
      return Stream.value(const <Order>[]);
    }

    if (_userOrdersStreamUid != userId || _userOrdersStream == null) {
      _userOrdersStreamUid = userId;
      _userOrdersStream = _watchMergedOrders(userId);
    }
    return _userOrdersStream!;
  }

  Stream<List<Order>> _watchMergedOrders(String userId) {
    late StreamController<List<Order>> controller;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? subSub;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? subTop;

    var subDocs = const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    var topDocs = const <QueryDocumentSnapshot<Map<String, dynamic>>>[];

    void emit() {
      final map = <String, Order>{};
      for (final d in subDocs) {
        try {
          final data = d.data();
          final o = Order.fromFirestore(data, d.id);
          map[o.id] = o;
        } catch (_) {}
      }
      for (final d in topDocs) {
        try {
          final data = d.data();
          if ((data['userId'] ?? '').toString() != userId) continue;
          final o = Order.fromFirestore(data, d.id);
          map[o.id] = o;
        } catch (_) {}
      }
      final list = map.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (!controller.isClosed) controller.add(list);
    }

    controller = StreamController<List<Order>>.broadcast(
      onListen: () {
        emit();

        subSub = FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('orders')
            .snapshots()
            .listen(
          (snap) {
            subDocs = snap.docs;
            emit();
          },
          onError: (Object e, StackTrace st) {
            if (!controller.isClosed) controller.addError(e, st);
          },
        );

        subTop = FirebaseFirestore.instance
            .collection('orders')
            .where('userId', isEqualTo: userId)
            .snapshots()
            .listen(
          (snap) {
            topDocs = snap.docs;
            emit();
          },
          onError: (_) {
            // Rules/index may block top-level reads; still show subcollection orders.
            topDocs = const [];
            emit();
          },
        );
      },
      onCancel: () {
        subSub?.cancel();
        subTop?.cancel();
      },
    );

    return controller.stream;
  }
}
