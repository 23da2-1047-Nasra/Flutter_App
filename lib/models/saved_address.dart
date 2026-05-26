import 'package:cloud_firestore/cloud_firestore.dart';

import 'user_profile.dart';

class SavedAddress {
  final String id;
  final String name;
  final String phone;
  final AddressDetails address;
  final DateTime createdAt;

  const SavedAddress({
    required this.id,
    required this.name,
    required this.phone,
    required this.address,
    required this.createdAt,
  });

  String get formattedLine => address.formatted;

  Map<String, dynamic> toMap() => {
        'name': name,
        'phone': phone,
        'address': address.toMap(),
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory SavedAddress.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawCreated = data['createdAt'];
    DateTime createdAt = DateTime.now();
    if (rawCreated is Timestamp) createdAt = rawCreated.toDate();
    return SavedAddress(
      id: doc.id,
      name: (data['name'] ?? '').toString(),
      phone: (data['phone'] ?? '').toString(),
      address: AddressDetails.fromMap(data['address'] as Map<String, dynamic>?),
      createdAt: createdAt,
    );
  }
}

