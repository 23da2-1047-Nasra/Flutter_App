class Constants {
  /// SharedPreferences key for “Remember me” email on the login screen.
  static const String loginRememberEmailKey = 'login_remember_email';

  /// Firebase Auth → Sign-in method → OpenID Connect: use the same Provider ID here.
  static const String linkedinOidcProviderId = 'oidc.linkedin';

  /// CORS-friendly placeholder (works on Flutter web); avoid via.placeholder.com.
  static const String defaultProductImage =
      'https://images.unsplash.com/photo-1483985988355-763728e1935b?w=600&q=80';
  static const String appName = 'E-Commerce App';
  static const String supportEmail = 'support@ecommerceapp.com';
  
  static const List<String> defaultCategories = [
    'Electronics',
    'Clothing',
    'Books',
    'Home & Garden',
    'Sports',
    'Toys',
    'Food',
    'Beauty',
    'Other',
  ];

  static const Map<String, String> categoryIcons = {
    'Electronics': '📱',
    'Clothing': '👕',
    'Books': '📚',
    'Home & Garden': '🏠',
    'Sports': '⚽',
    'Toys': '🧸',
    'Food': '🍔',
    'Beauty': '💄',
    'Other': '📦',
  };
}
