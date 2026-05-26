import 'package:cloud_firestore/cloud_firestore.dart';

class SavedCard {
  final String id;
  /// `visa` | `mastercard`
  final String brand;
  final String cardNumber;
  final String expiryDate; // MM/YY
  final String cvc;
  final DateTime createdAt;

  const SavedCard({
    required this.id,
    required this.brand,
    required this.cardNumber,
    required this.expiryDate,
    required this.cvc,
    required this.createdAt,
  });

  String get last4 {
    final digits = cardNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.length <= 4) return digits;
    return digits.substring(digits.length - 4);
  }

  String get masked {
    final l4 = last4;
    return l4.isEmpty ? '•••• •••• •••• ••••' : '•••• •••• •••• $l4';
  }

  Map<String, dynamic> toMap() => {
        'brand': brand,
        'cardNumber': cardNumber,
        'expiryDate': expiryDate,
        'cvc': cvc,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory SavedCard.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawCreated = data['createdAt'];
    DateTime createdAt = DateTime.now();
    if (rawCreated is Timestamp) createdAt = rawCreated.toDate();
    return SavedCard(
      id: doc.id,
      brand: (data['brand'] ?? '').toString(),
      cardNumber: (data['cardNumber'] ?? '').toString(),
      expiryDate: (data['expiryDate'] ?? '').toString(),
      cvc: (data['cvc'] ?? '').toString(),
      createdAt: createdAt,
    );
  }
}

