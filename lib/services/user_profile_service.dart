import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fa;
import 'package:flutter/foundation.dart';
import '../models/saved_address.dart';
import '../models/saved_card.dart';
import '../models/user_profile.dart';
import 'firebase_service.dart';
import 'storage_service.dart';

class UserProfileService extends ChangeNotifier {
  final FirebaseService _firebase = FirebaseService();
  final CollectionReference<Map<String, dynamic>> _users = FirebaseFirestore
      .instance
      .collection('users');
  CollectionReference<Map<String, dynamic>> _addressesRef(String uid) =>
      _users.doc(uid).collection('addresses');
  CollectionReference<Map<String, dynamic>> _cardsRef(String uid) =>
      _users.doc(uid).collection('cards');

  UserProfile? _profile;
  UserProfile? get profile => _profile;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profileSub;
  /// Avoid tearing down the Firestore listener when [authStateChanges] re-fires for the
  /// same uid (e.g. after [updatePhotoURL]), which was clearing [profile] mid-save.
  String? _profileStreamUid;

  UserProfileService() {
    _firebase.authStateChanges.listen((user) async {
      if (user == null) {
        await _profileSub?.cancel();
        _profileSub = null;
        _profileStreamUid = null;
        _profile = null;
        notifyListeners();
        return;
      }

      final uid = user.uid;
      if (_profileStreamUid == uid && _profileSub != null) {
        return;
      }

      await _profileSub?.cancel();
      _profileSub = null;
      _profileStreamUid = uid;
      _profile = null;
      notifyListeners();

      await ensureUserDocument(user);

      _profileSub = _users.doc(uid).snapshots().listen((snap) {
        if (snap.exists && snap.data() != null) {
          _profile = UserProfile.fromFirestore(snap.data()!, uid);
        } else {
          _profile = null;
        }
        notifyListeners();
      });
    });
  }

  @override
  void dispose() {
    _profileSub?.cancel();
    super.dispose();
  }

  String _newPublicId() {
    return (10000 + Random().nextInt(90000)).toString();
  }

  Future<void> ensureUserDocument(fa.User user) async {
    final ref = _users.doc(user.uid);
    final snap = await ref.get();

    final email = user.email ?? '';
    final name = user.displayName ?? email.split('@').first;
    final username = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '_')
        .replaceAll(RegExp(r'_+'), '_');

    if (!snap.exists) {
      await ref.set({
        'email': email,
        'name': name,
        'fullName': name,
        'username': username.isEmpty
            ? 'user_${user.uid.substring(0, 6)}'
            : username,
        'publicUserId': _newPublicId(),
        'profilePictureUrl': user.photoURL ?? '',
        'phone': '',
        'gender': '',
        'dateOfBirth': null,
        'accountClosed': false,
        'defaultAddressId': '',
        'defaultAddress': '',
        'address': {
          'street': '',
          'city': '',
          'state': '',
          'postalCode': '',
          'country': '',
        },
        'notificationsEnabled': true,
        'accountPrivacyAnalytics': true,
        'bankAccountInfo': '',
        'bankAccount': {
          'bankName': '',
          'accountHolder': '',
          'accountNumber': '',
          'routingOrIban': '',
          'notes': '',
        },
        'selectedPaymentMethod': 'cash_on_delivery',
        'selectedCardId': '',
        'appTheme': 'light',
        'createdAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      });
      return;
    }

    final data = snap.data()!;
    final updates = <String, dynamic>{};
    if (email.isNotEmpty && (data['email'] ?? '').toString() != email) {
      updates['email'] = email;
    }
    if ((data['publicUserId'] ?? '').toString().isEmpty) {
      updates['publicUserId'] = _newPublicId();
    }
    if ((data['fullName'] ?? '').toString().isEmpty && name.isNotEmpty) {
      updates['fullName'] = name;
      updates['name'] = name;
    }
    if ((data['username'] ?? '').toString().isEmpty) {
      updates['username'] = username.isEmpty
          ? 'user_${user.uid.substring(0, 6)}'
          : username;
    }
    if (data['address'] == null) {
      updates['address'] = {
        'street': (data['defaultAddress'] ?? '').toString(),
        'city': '',
        'state': '',
        'postalCode': '',
        'country': '',
      };
    }
    if ((data['defaultAddressId'] ?? '').toString().isEmpty) {
      updates['defaultAddressId'] = '';
    }
    if (data['bankAccount'] == null) {
      updates['bankAccount'] = {
        'bankName': '',
        'accountHolder': '',
        'accountNumber': '',
        'routingOrIban': '',
        'notes': (data['bankAccountInfo'] ?? '').toString(),
      };
    }
    if ((data['selectedPaymentMethod'] ?? '').toString().isEmpty) {
      updates['selectedPaymentMethod'] = 'cash_on_delivery';
    }
    if (data['selectedCardId'] == null) {
      updates['selectedCardId'] = '';
    }
    if ((data['appTheme'] ?? '').toString().isEmpty) {
      updates['appTheme'] = 'light';
    }

    // Ensure canonical Firestore field `profilePictureUrl` exists and backfill from legacy keys / Auth.
    final resolvedPicture = UserProfile.profilePictureUrlFromFirestoreData(
      data,
      fallbackPhotoUrl: user.photoURL,
    );
    final rawPic = data['profilePictureUrl'];
    final hasPicKey = data.containsKey('profilePictureUrl');
    final currentPic = hasPicKey && rawPic is String ? rawPic.trim() : '';
    if (!hasPicKey || rawPic == null || rawPic is! String) {
      updates['profilePictureUrl'] = resolvedPicture;
    } else if (currentPic.isEmpty && resolvedPicture.isNotEmpty) {
      updates['profilePictureUrl'] = resolvedPicture;
    }

    if (updates.isNotEmpty) {
      updates['updatedAt'] = DateTime.now().toIso8601String();
      await ref.update(updates);
    }
  }

  Stream<UserProfile?> profileStream() {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return Stream.value(null);
    return _users.doc(uid).snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return UserProfile.fromFirestore(snap.data()!, uid);
    });
  }

  Future<void> updateFullName(String value) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    await _users.doc(uid).update({
      'fullName': value,
      'name': value,
      'updatedAt': DateTime.now().toIso8601String(),
    });
    await _firebase.auth.currentUser?.updateDisplayName(value);
  }

  Future<void> updateUsername(String value) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    await _users.doc(uid).update({
      'username': value,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> updatePhone(String value) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    await _users.doc(uid).update({
      'phone': value,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> updateGender(String value) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    await _users.doc(uid).update({
      'gender': value,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> updateDateOfBirth(DateTime? value) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    await _users.doc(uid).update({
      'dateOfBirth': value?.toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  /// Stores a cache-busted URL so [CachedNetworkImage] refetches after overwrite.
  static String profilePictureUrlWithCacheBust(String url) {
    if (url.isEmpty) return url;
    final sep = url.contains('?') ? '&' : '?';
    return '$url${sep}t=${DateTime.now().millisecondsSinceEpoch}';
  }

  /// True if [input] is a plausible absolute `http` / `https` URL (for pasted image links).
  static bool isHttpOrHttpsUrl(String input) {
    final u = Uri.tryParse(input.trim());
    if (u == null) return false;
    if (u.scheme != 'http' && u.scheme != 'https') return false;
    return u.host.isNotEmpty;
  }

  /// Saves a profile image **link** to Firestore `users/{uid}.profilePictureUrl` (no Storage upload).
  /// Use for URLs pasted in the app or in the Firebase console. Empty string clears the photo.
  Future<void> updateProfilePictureFromLink(String raw) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      await clearProfilePicture();
      return;
    }
    if (!isHttpOrHttpsUrl(trimmed)) {
      throw FormatException(
        'Use a full image link starting with https:// or http://',
      );
    }

    final previousUrl = _profile?.profilePictureUrl ?? '';
    if (_profile != null) {
      _profile = _profile!.copyWith(profilePictureUrl: trimmed);
      notifyListeners();
    }

    final authUser = _firebase.auth.currentUser;
    final now = DateTime.now().toIso8601String();
    try {
      await _users.doc(uid).set(
        {
          'profilePictureUrl': trimmed,
          'updatedAt': now,
        },
        SetOptions(merge: true),
      );
      authUser?.updatePhotoURL(trimmed).catchError((_) {});
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('UserProfileService: profile link persist failed: $e\n$st');
      }
      if (_profile != null && _profile!.profilePictureUrl == trimmed) {
        _profile = _profile!.copyWith(profilePictureUrl: previousUrl);
        notifyListeners();
      }
      rethrow;
    }
  }

  Future<void> updateProfilePictureUrl(String url) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    final storedUrl = profilePictureUrlWithCacheBust(url);
    final previousUrl = _profile?.profilePictureUrl ?? '';

    if (_profile != null) {
      _profile = _profile!.copyWith(profilePictureUrl: storedUrl);
      notifyListeners();
    }

    final authUser = _firebase.auth.currentUser;
    final now = DateTime.now().toIso8601String();
    try {
      await _users.doc(uid).set(
        {
          'profilePictureUrl': storedUrl,
          'updatedAt': now,
        },
        SetOptions(merge: true),
      );
      authUser?.updatePhotoURL(url).catchError((_) {});
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('UserProfileService: profile picture persist failed: $e\n$st');
      }
      if (_profile != null && _profile!.profilePictureUrl == storedUrl) {
        _profile = _profile!.copyWith(profilePictureUrl: previousUrl);
        notifyListeners();
      }
      rethrow;
    }
  }

  /// Clears profile photo in Firestore, removes Firebase Storage object, and clears Auth photo URL.
  Future<void> clearProfilePicture() async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    final previousUrl = _profile?.profilePictureUrl ?? '';

    if (_profile != null) {
      _profile = _profile!.copyWith(profilePictureUrl: '');
      notifyListeners();
    }

    final authUser = _firebase.auth.currentUser;
    final now = DateTime.now().toIso8601String();
    try {
      await _users.doc(uid).set(
        {
          'profilePictureUrl': '',
          'updatedAt': now,
        },
        SetOptions(merge: true),
      );
      authUser?.updatePhotoURL(null).catchError((_) {});
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('UserProfileService: clear profile picture Firestore failed: $e\n$st');
      }
      if (_profile != null && _profile!.profilePictureUrl.isEmpty && previousUrl.isNotEmpty) {
        _profile = _profile!.copyWith(profilePictureUrl: previousUrl);
        notifyListeners();
      }
      rethrow;
    }

    try {
      await StorageService().deleteUserAvatar(uid);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('UserProfileService: deleteUserAvatar: $e');
      }
    }
  }

  Future<void> markAccountClosed() async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    await _users.doc(uid).update({
      'accountClosed': true,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  /// Deletes Firestore data, Storage files, and the Firebase Auth user.
  /// Returns `null` on success, or an error message string.
  Future<String?> permanentlyDeleteAccountData() async {
    final user = _firebase.auth.currentUser;
    if (user == null) return 'Not signed in';
    final uid = user.uid;
    final storage = StorageService();

    Future<void> deleteSubcollection(
      CollectionReference<Map<String, dynamic>> col,
    ) async {
      const batchSize = 400;
      while (true) {
        final snap = await col.limit(batchSize).get();
        if (snap.docs.isEmpty) break;
        final batch = FirebaseFirestore.instance.batch();
        for (final d in snap.docs) {
          batch.delete(d.reference);
        }
        await batch.commit();
      }
    }

    try {
      await storage.deleteAllUserFiles(uid);

      await deleteSubcollection(_addressesRef(uid));
      await deleteSubcollection(_cardsRef(uid));
      await deleteSubcollection(_users.doc(uid).collection('orders'));

      await FirebaseFirestore.instance.collection('cart').doc(uid).delete();
      await FirebaseFirestore.instance.collection('wishlists').doc(uid).delete();

      while (true) {
        final orderSnap = await FirebaseFirestore.instance
            .collection('orders')
            .where('userId', isEqualTo: uid)
            .limit(400)
            .get();
        if (orderSnap.docs.isEmpty) break;
        final batch = FirebaseFirestore.instance.batch();
        for (final d in orderSnap.docs) {
          batch.delete(d.reference);
        }
        await batch.commit();
      }

      await _users.doc(uid).delete();
    } catch (e) {
      return e.toString();
    }

    try {
      await user.delete();
    } on fa.FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        return 'For security, sign in again, then try closing your account.';
      }
      return e.message ?? e.code;
    } catch (e) {
      return e.toString();
    }

    _profile = null;
    notifyListeners();
    return null;
  }

  Future<void> updateDefaultAddress(String value) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    await _users.doc(uid).update({
      'defaultAddress': value,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  /// Saves structured shipping address and a single-line `defaultAddress` for checkout.
  Future<void> updateShippingAddress(AddressDetails address) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    final formatted = address.formatted;
    await _users.doc(uid).update({
      'address': address.toMap(),
      'defaultAddress': formatted,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Stream<List<SavedAddress>> watchAddresses() {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return Stream.value(const []);
    return _addressesRef(uid).snapshots().map((snap) {
      final list = snap.docs.map(SavedAddress.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<String?> addAddress({
    required String name,
    required String phone,
    required AddressDetails address,
    bool makeDefault = false,
  }) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return null;
    final doc = await _addressesRef(uid).add({
      'name': name,
      'phone': phone,
      'address': address.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    // If it's the first address or explicitly selected as default, set it.
    if (makeDefault || ((_profile?.defaultAddressId ?? '').isEmpty)) {
      await setDefaultAddress(doc.id);
    }
    return doc.id;
  }

  Future<void> updateAddress({
    required String addressId,
    required String name,
    required String phone,
    required AddressDetails address,
  }) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    await _addressesRef(uid).doc(addressId).update({
      'name': name,
      'phone': phone,
      'address': address.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setDefaultAddress(String addressId) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    final doc = await _addressesRef(uid).doc(addressId).get();
    if (!doc.exists || doc.data() == null) return;
    final saved = SavedAddress.fromDoc(doc);

    // Keep legacy single-address fields in sync so existing checkout/order logic
    // continues to work without refactors.
    final formatted = saved.address.formatted;
    await _users.doc(uid).update({
      'defaultAddressId': addressId,
      'address': saved.address.toMap(),
      'defaultAddress': formatted,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> updateBankAccountDetails(BankAccountDetails bank) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    final summary = [
      bank.bankName,
      bank.accountHolder,
      bank.accountNumber,
      bank.routingOrIban,
    ].where((s) => s.trim().isNotEmpty).join(' · ');
    await _users.doc(uid).update({
      'bankAccount': bank.toMap(),
      'bankAccountInfo': summary.isNotEmpty ? summary : bank.notes,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> updateAppTheme(String value) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    const allowed = {'light', 'dark'};
    final v = allowed.contains(value) ? value : 'light';
    await _users.doc(uid).update({
      'appTheme': v,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> setNotificationsEnabled(bool value) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    await _users.doc(uid).update({
      'notificationsEnabled': value,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> setAccountPrivacyAnalytics(bool value) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    await _users.doc(uid).update({
      'accountPrivacyAnalytics': value,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> updateBankAccountInfo(String value) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    await _users.doc(uid).update({
      'bankAccountInfo': value,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Stream<List<SavedCard>> watchCards() {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return Stream.value(const []);
    return _cardsRef(uid).snapshots().map((snap) {
      final list = snap.docs.map(SavedCard.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<String?> addCard({
    required String brand,
    required String cardNumber,
    required String expiryDate,
    required String cvc,
    bool makeSelected = true,
  }) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return null;
    final doc = await _cardsRef(uid).add({
      'brand': brand,
      'cardNumber': cardNumber,
      'expiryDate': expiryDate,
      'cvc': cvc,
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (makeSelected) {
      await setSelectedCard(cardId: doc.id, paymentMethod: brand);
    }
    return doc.id;
  }

  Future<void> setSelectedCard({
    required String cardId,
    required String paymentMethod,
  }) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    await _users.doc(uid).update({
      'selectedCardId': cardId,
      'selectedPaymentMethod': paymentMethod,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> setSelectedPaymentMethod(String paymentMethod) async {
    final uid = _firebase.currentUser?.uid;
    if (uid == null) return;
    await _users.doc(uid).update({
      'selectedPaymentMethod': paymentMethod,
      if (paymentMethod == 'cash_on_delivery') 'selectedCardId': '',
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }
}
