# Flutter E-Commerce App with Firebase

A complete e-commerce mobile application built with Flutter and Firebase integration.

## Features

### User Features
- **Authentication**: Sign up, login, logout with email/password
- **Product Browsing**: View products with search and category filtering
- **Product Details**: Detailed product view with images and descriptions
- **Shopping Cart**: Add/remove items, update quantities
- **Checkout**: Complete order process with shipping information
- **Order History**: View past orders and order status
- **User Profile**: Manage account settings

### Admin Features
- **Product Management**: Add, edit, delete products
- **Image Upload**: Upload product images to Firebase Storage
- **Order Management**: View and update order statuses
- **Admin Dashboard**: Tabbed interface for products and orders

## Technical Stack

- **Frontend**: Flutter
- **Backend**: Firebase
- **Database**: Cloud Firestore
- **Authentication**: Firebase Auth
- **Storage**: Firebase Storage
- **State Management**: Provider
- **Image Caching**: Cached Network Image

## Project Structure

```
lib/
├── models/           # Data models
│   ├── product.dart
│   ├── cart_item.dart
│   └── order.dart
├── services/         # Firebase and business logic
│   ├── firebase_service.dart
│   ├── auth_service.dart
│   ├── product_service.dart
│   ├── cart_service.dart
│   └── storage_service.dart
├── screens/          # UI screens
│   ├── login_screen.dart
│   ├── home_screen.dart
│   ├── product_detail_screen.dart
│   ├── cart_screen.dart
│   ├── checkout_screen.dart
│   ├── profile_screen.dart
│   ├── orders_screen.dart
│   ├── admin_panel_screen.dart
│   ├── admin_product_screen.dart
│   └── admin_orders_screen.dart
├── widgets/          # Reusable UI components
│   └── product_card.dart
├── utils/            # Utility functions and constants
│   └── constants.dart
└── main.dart         # App entry point
```

## Setup Instructions

### 1. Firebase Setup

1. Create a new Firebase project at [Firebase Console](https://console.firebase.google.com/)
2. Enable the following services:
   - Authentication (Email/Password)
   - Cloud Firestore
   - Storage

### 2. Flutter Configuration

1. Add your Firebase configuration files:
   - For Android: `android/app/google-services.json`
   - For iOS: `ios/Runner/GoogleService-Info.plist`

2. Install dependencies:
   ```bash
   flutter pub get
   ```

### 3. Platform Configuration

#### Android
Add to `android/app/build.gradle`:
```gradle
apply plugin: 'com.google.gms.google-services'
```

Add to `android/build.gradle`:
```gradle
buildscript {
    dependencies {
        classpath 'com.google.gms:google-services:4.3.15'
    }
}
```

#### iOS
Add to `ios/Runner/Info.plist`:
```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>This app needs access to photo library to upload product images</string>
```

### 4. Run the App

```bash
flutter run
```

## Usage

### For Users
1. **Sign Up/Login**: Create an account or login with existing credentials
2. **Browse Products**: View products by category or search
3. **Add to Cart**: Select products and add to shopping cart
4. **Checkout**: Provide shipping details and complete order
5. **Track Orders**: View order history and status

### For Admins
1. **Access Admin Panel**: Navigate to admin features (you may need to implement role-based access)
2. **Manage Products**: Add new products, edit existing ones, upload images
3. **Manage Orders**: View all orders and update their status

## Database Schema

### Products Collection
```dart
{
  'name': String,
  'description': String,
  'price': double,
  'imageUrl': String,
  'category': String,
  'stock': int,
  'tags': List<String>,
  'createdAt': DateTime,
  'updatedAt': DateTime,
}
```

### Users Collection
```dart
{
  'name': String,
  'email': String,
  'createdAt': DateTime,
}
```

### Orders Collection
```dart
{
  'userId': String,
  'items': List<CartItem>,
  'totalAmount': double,
  'status': String, // pending, processing, shipped, delivered, cancelled
  'shippingAddress': String,
  'createdAt': DateTime,
  'deliveredAt': DateTime?, // optional
}
```

### Cart Collection (per user)
```dart
{
  'items': List<CartItem>,
  'updatedAt': DateTime,
}
```

## Future Enhancements

- Payment gateway integration
- Push notifications
- Product reviews and ratings
- Wishlist functionality
- Advanced search and filtering
- Multi-language support
- Dark mode
- Analytics and reporting

## Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## License

This project is licensed under the MIT License.
