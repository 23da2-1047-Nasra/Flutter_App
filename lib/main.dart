import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'services/firebase_service.dart';
import 'services/auth_service.dart';
import 'services/cart_service.dart';
import 'services/user_profile_service.dart';
import 'services/wishlist_service.dart';
import 'services/theme_mode_service.dart';
import 'services/currency_service.dart';
import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/register_screen.dart';
import 'screens/modern_home_screen_new.dart';
import 'screens/cart_screen.dart';
import 'screens/account_settings_screen.dart';
import 'screens/orders_screen.dart';
import 'theme/app_theme.dart';
import 'screens/order_success_screen.dart';
import 'screens/fashion_product_detail_screen.dart';
import 'screens/checkout_screen.dart';
import 'screens/admin_panel_screen.dart';
import 'screens/advanced_search_screen.dart';
import 'widgets/profile_theme_sync.dart';
import 'models/product.dart';
import 'services/store_data_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await FirebaseService().initialize();
  // Run any Firestore backfills in a throttled way to avoid startup jank.
  // (Runs at most once per day; does not block startup.)
  StoreDataService().ensureProductSubImageUrlsField();
  final themeModeService = ThemeModeService();
  await themeModeService.load();
  final currencyService = CurrencyService();
  await currencyService.load();
  runApp(MyApp(themeModeService: themeModeService, currencyService: currencyService));
}

class MyApp extends StatelessWidget {
  final ThemeModeService themeModeService;
  final CurrencyService currencyService;

  const MyApp({super.key, required this.themeModeService, required this.currencyService});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => CartService()),
        ChangeNotifierProvider(create: (_) => UserProfileService()),
        ChangeNotifierProvider(create: (_) => WishlistService()),
        ChangeNotifierProvider.value(value: themeModeService),
        ChangeNotifierProvider.value(value: currencyService),
      ],
      child: Consumer<ThemeModeService>(
        builder: (context, themeMode, _) {
          return ProfileThemeSync(
            child: MaterialApp(
              title: 'Luxe Loom',
              theme: buildLightTheme(),
              darkTheme: buildDarkTheme(),
              themeMode: themeMode.themeMode,
              home: const SplashScreen(),
              routes: {
                '/login': (context) => const LoginScreen(),
                '/register': (context) => const RegisterScreen(),
                '/onboarding': (context) => const OnboardingScreen(),
                '/home': (context) => const ModernHomeScreen(),
                '/cart': (context) => const CartScreen(),
                '/checkout': (context) => const CheckoutScreen(),
                '/profile': (context) => const AccountSettingsScreen(),
                '/orders': (context) => const OrdersScreen(),
                '/order-success': (context) => const OrderSuccessScreen(),
                '/admin': (context) => const AdminPanelScreen(),
                '/search': (context) {
                  final args =
                      ModalRoute.of(context)?.settings.arguments;
                  if (args is Map<String, dynamic>) {
                    return AdvancedSearchScreen(
                      initialQuery: args['query']?.toString() ?? '',
                      initialCategory: args['category']?.toString() ?? 'All',
                    );
                  }
                  return const AdvancedSearchScreen();
                },
              },
              onGenerateRoute: (settings) {
                if (settings.name == '/product-detail') {
                  final product = settings.arguments as Product;
                  return MaterialPageRoute(
                    builder: (context) =>
                        FashionProductDetailScreen(product: product),
                  );
                }
                return null;
              },
            ),
          );
        },
      ),
    );
  }
}
