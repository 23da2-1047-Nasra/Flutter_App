import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/promo_banner.dart';

class PromoBannerService {
  final CollectionReference<Map<String, dynamic>> _collection =
      FirebaseFirestore.instance.collection('promo_banner');

  Stream<List<PromoBanner>> watchPromoBanners() {
    return _collection.limit(24).snapshots().map((snapshot) {
      final banners = <PromoBanner>[];
      for (final doc in snapshot.docs) {
        try {
          banners.add(PromoBanner.fromFirestore(doc.data(), doc.id));
        } catch (_) {}
      }
      banners.sort((a, b) => a.order.compareTo(b.order));
      return banners
          .where(
            (b) =>
                b.enabled &&
                (b.title.trim().isNotEmpty ||
                    b.mediaUrl.trim().isNotEmpty ||
                    b.imageUrl.trim().isNotEmpty),
          )
          .toList(growable: false);
    });
  }
}

