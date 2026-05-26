import 'package:cloud_firestore/cloud_firestore.dart';

class AddressDetails {
  final String street;
  final String city;
  final String state;
  final String postalCode;
  final String country;

  const AddressDetails({
    this.street = '',
    this.city = '',
    this.state = '',
    this.postalCode = '',
    this.country = '',
  });

  bool get isEmpty =>
      street.isEmpty &&
      city.isEmpty &&
      state.isEmpty &&
      postalCode.isEmpty &&
      country.isEmpty;

  String get formatted {
    final parts = <String>[
      street,
      city,
      state,
      postalCode,
      country,
    ].where((s) => s.trim().isNotEmpty).map((s) => s.trim()).toList();
    return parts.join(', ');
  }

  Map<String, dynamic> toMap() => {
    'street': street,
    'city': city,
    'state': state,
    'postalCode': postalCode,
    'country': country,
  };

  factory AddressDetails.fromMap(Map<String, dynamic>? m) {
    if (m == null) return const AddressDetails();
    return AddressDetails(
      street: (m['street'] ?? '').toString(),
      city: (m['city'] ?? '').toString(),
      state: (m['state'] ?? '').toString(),
      postalCode: (m['postalCode'] ?? '').toString(),
      country: (m['country'] ?? '').toString(),
    );
  }
}

class BankAccountDetails {
  final String bankName;
  final String accountHolder;
  final String accountNumber;
  final String routingOrIban;
  final String notes;

  const BankAccountDetails({
    this.bankName = '',
    this.accountHolder = '',
    this.accountNumber = '',
    this.routingOrIban = '',
    this.notes = '',
  });

  bool get isEmpty =>
      bankName.isEmpty &&
      accountHolder.isEmpty &&
      accountNumber.isEmpty &&
      routingOrIban.isEmpty &&
      notes.isEmpty;

  Map<String, dynamic> toMap() => {
    'bankName': bankName,
    'accountHolder': accountHolder,
    'accountNumber': accountNumber,
    'routingOrIban': routingOrIban,
    'notes': notes,
  };

  factory BankAccountDetails.fromMap(Map<String, dynamic>? m) {
    if (m == null) return const BankAccountDetails();
    return BankAccountDetails(
      bankName: (m['bankName'] ?? '').toString(),
      accountHolder: (m['accountHolder'] ?? '').toString(),
      accountNumber: (m['accountNumber'] ?? '').toString(),
      routingOrIban: (m['routingOrIban'] ?? '').toString(),
      notes: (m['notes'] ?? '').toString(),
    );
  }
}

class UserProfile {
  final String uid;
  final String email;
  final String fullName;
  final String username;
  final String publicUserId;
  /// Firestore: **`profilePictureUrl`** — image download URL, or `''` if none.
  final String profilePictureUrl;
  final String phone;
  final String gender;
  final DateTime? dateOfBirth;
  final bool accountClosed;
  final String defaultAddressId;
  final String defaultAddress;
  final AddressDetails address;
  final bool notificationsEnabled;
  final bool accountPrivacyAnalytics;
  final String bankAccountInfo;
  final BankAccountDetails bankAccount;
  /// `cash_on_delivery` | `visa` | `mastercard`
  final String selectedPaymentMethod;
  final String selectedCardId;

  /// Firestore: `light` | `dark`
  final String appTheme;

  UserProfile({
    required this.uid,
    required this.email,
    required this.fullName,
    required this.username,
    required this.publicUserId,
    required this.profilePictureUrl,
    required this.phone,
    required this.gender,
    required this.dateOfBirth,
    this.accountClosed = false,
    this.defaultAddressId = '',
    this.defaultAddress = '',
    this.address = const AddressDetails(),
    this.notificationsEnabled = true,
    this.accountPrivacyAnalytics = true,
    this.bankAccountInfo = '',
    this.bankAccount = const BankAccountDetails(),
    this.selectedPaymentMethod = 'cash_on_delivery',
    this.selectedCardId = '',
    this.appTheme = 'light',
  });

  /// Canonical Firestore field: **`profilePictureUrl`** (string URL or `''`).
  /// Falls back to common legacy keys so older `users/{uid}` documents still load.
  static String profilePictureUrlFromFirestoreData(
    Map<String, dynamic> data, {
    String? fallbackPhotoUrl,
  }) {
    String norm(dynamic v) {
      if (v == null) return '';
      if (v is String) return v.trim();
      return v.toString().trim();
    }

    final primary = norm(data['profilePictureUrl']);
    if (primary.isNotEmpty) return primary;

    for (final key in [
      'photoUrl',
      'avatarUrl',
      'profileImageUrl',
      'profile_photo',
      'photoURL',
    ]) {
      final u = norm(data[key]);
      if (u.isNotEmpty) return u;
    }

    return norm(fallbackPhotoUrl);
  }

  factory UserProfile.fromFirestore(Map<String, dynamic> data, String uid) {
    DateTime? dob;
    final raw = data['dateOfBirth'];
    if (raw is String && raw.isNotEmpty) {
      dob = DateTime.tryParse(raw);
    } else if (raw is Timestamp) {
      dob = raw.toDate();
    }

    final addrMap = data['address'];
    AddressDetails address = addrMap is Map<String, dynamic>
        ? AddressDetails.fromMap(addrMap)
        : const AddressDetails();
    final legacyAddr = (data['defaultAddress'] ?? '').toString();
    if (address.isEmpty && legacyAddr.isNotEmpty) {
      address = AddressDetails(street: legacyAddr);
    }

    final bankMap = data['bankAccount'];
    BankAccountDetails bank = bankMap is Map<String, dynamic>
        ? BankAccountDetails.fromMap(bankMap)
        : const BankAccountDetails();
    final legacyBank = (data['bankAccountInfo'] ?? '').toString();
    if (bank.isEmpty && legacyBank.isNotEmpty) {
      bank = BankAccountDetails(notes: legacyBank);
    }

    return UserProfile(
      uid: uid,
      email: data['email'] ?? '',
      fullName: data['fullName'] ?? data['name'] ?? '',
      username: data['username'] ?? '',
      publicUserId: data['publicUserId'] ?? '',
      profilePictureUrl: profilePictureUrlFromFirestoreData(data),
      phone: data['phone'] ?? '',
      gender: data['gender'] ?? '',
      dateOfBirth: dob,
      accountClosed: data['accountClosed'] == true,
      defaultAddressId: (data['defaultAddressId'] ?? '').toString(),
      defaultAddress: data['defaultAddress'] ?? '',
      address: address,
      notificationsEnabled: data['notificationsEnabled'] != false,
      accountPrivacyAnalytics: data['accountPrivacyAnalytics'] != false,
      bankAccountInfo: data['bankAccountInfo'] ?? '',
      bankAccount: bank,
      selectedPaymentMethod:
          (data['selectedPaymentMethod'] ?? 'cash_on_delivery').toString(),
      selectedCardId: (data['selectedCardId'] ?? '').toString(),
      appTheme: (data['appTheme'] ?? 'light').toString(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'fullName': fullName,
      'username': username,
      'publicUserId': publicUserId,
      'profilePictureUrl': profilePictureUrl,
      'phone': phone,
      'gender': gender,
      'dateOfBirth': dateOfBirth?.toIso8601String(),
      'accountClosed': accountClosed,
      'defaultAddressId': defaultAddressId,
      'defaultAddress': defaultAddress,
      'address': address.toMap(),
      'notificationsEnabled': notificationsEnabled,
      'accountPrivacyAnalytics': accountPrivacyAnalytics,
      'bankAccountInfo': bankAccountInfo,
      'bankAccount': bankAccount.toMap(),
      'selectedPaymentMethod': selectedPaymentMethod,
      'selectedCardId': selectedCardId,
      'appTheme': appTheme,
      'updatedAt': DateTime.now().toIso8601String(),
    };
  }

  UserProfile copyWith({
    String? email,
    String? fullName,
    String? username,
    String? publicUserId,
    String? profilePictureUrl,
    String? phone,
    String? gender,
    DateTime? dateOfBirth,
    bool? accountClosed,
    String? defaultAddressId,
    String? defaultAddress,
    AddressDetails? address,
    bool? notificationsEnabled,
    bool? accountPrivacyAnalytics,
    String? bankAccountInfo,
    BankAccountDetails? bankAccount,
    String? selectedPaymentMethod,
    String? selectedCardId,
    String? appTheme,
  }) {
    return UserProfile(
      uid: uid,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      publicUserId: publicUserId ?? this.publicUserId,
      profilePictureUrl: profilePictureUrl ?? this.profilePictureUrl,
      phone: phone ?? this.phone,
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      accountClosed: accountClosed ?? this.accountClosed,
      defaultAddressId: defaultAddressId ?? this.defaultAddressId,
      defaultAddress: defaultAddress ?? this.defaultAddress,
      address: address ?? this.address,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      accountPrivacyAnalytics:
          accountPrivacyAnalytics ?? this.accountPrivacyAnalytics,
      bankAccountInfo: bankAccountInfo ?? this.bankAccountInfo,
      bankAccount: bankAccount ?? this.bankAccount,
      selectedPaymentMethod:
          selectedPaymentMethod ?? this.selectedPaymentMethod,
      selectedCardId: selectedCardId ?? this.selectedCardId,
      appTheme: appTheme ?? this.appTheme,
    );
  }
}
