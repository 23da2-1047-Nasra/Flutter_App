import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _pageIndex = 0;

  static const double _defaultSpace = 24;
  static const double _spaceBtwItems = 16;

  static const _pages = <_OnboardingData>[
    _OnboardingData(
      image: 'assets/images/on_boarding_images/sammy-line-searching.gif',
      title: 'Choose your product',
      subTitle:
          'Welcome to a World of Limitless Choices - Your Perfect Product Awaits!',
    ),
    _OnboardingData(
      image: 'assets/images/on_boarding_images/sammy-line-shopping.gif',
      title: 'Select Payment Method',
      subTitle:
          'For Seamless Transactions, Choose Your Payment Path - Your Convenience, Our Priority!',
    ),
    _OnboardingData(
      image: 'assets/images/on_boarding_images/sammy-line-delivery.gif',
      title: 'Deliver at your door step',
      subTitle:
          'From Our Doorstep to Yours - Swift, Secure, and Contactless Delivery!',
    ),
  ];

  Future<void> _finish() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('onboarding_complete', true);
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed('/login');
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) => setState(() => _pageIndex = index);

  Future<void> _goToPage(int index) async {
    await _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _next() async {
    if (_pageIndex >= _pages.length - 1) {
      await _finish();
      return;
    }
    await _goToPage(_pageIndex + 1);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final bottomButtonY = kBottomNavigationBarHeight + bottomInset;
    final activeDotColor = isDark ? Colors.white : Colors.black;
    final inactiveDotColor = isDark ? Colors.white24 : Colors.black12;
    final nextBg = isDark ? Theme.of(context).colorScheme.primary : Colors.black;

    return Scaffold(
      body: Stack(
        children: [
          /// Horizontal Scrollable Pages
          PageView(
            controller: _pageController,
            onPageChanged: _onPageChanged,
            children: _pages
                .map(
                  (p) => _OnboardingPage(
                    image: p.image,
                    title: p.title,
                    subTitle: p.subTitle,
                    screenHeight: size.height,
                    screenWidth: size.width,
                  ),
                )
                .toList(growable: false),
          ),

          /// Skip Button
          Positioned(
            top: topInset + 8,
            right: _defaultSpace,
            child: TextButton(
              onPressed: _finish,
              child: const Text('Skip'),
            ),
          ),

          /// Dot Navigation
          Positioned(
            bottom: bottomButtonY + 25,
            left: _defaultSpace,
            child: Row(
              children: List.generate(_pages.length, (i) {
                final active = i == _pageIndex;
                return GestureDetector(
                  onTap: () => _goToPage(i),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      width: active ? 18 : 8,
                      height: 6,
                      decoration: BoxDecoration(
                        color: active ? activeDotColor : inactiveDotColor,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),

          /// Circular Next Button
          Positioned(
            right: _defaultSpace,
            bottom: bottomButtonY,
            child: ElevatedButton(
              onPressed: _next,
              style: ElevatedButton.styleFrom(
                shape: const CircleBorder(),
                backgroundColor: nextBg,
                padding: const EdgeInsets.all(14),
                elevation: 2,
              ),
              child: const Icon(Icons.arrow_forward_ios_rounded, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingData {
  const _OnboardingData({
    required this.image,
    required this.title,
    required this.subTitle,
  });

  final String image;
  final String title;
  final String subTitle;
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.image,
    required this.title,
    required this.subTitle,
    required this.screenHeight,
    required this.screenWidth,
  });

  final String image;
  final String title;
  final String subTitle;
  final double screenHeight;
  final double screenWidth;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(_OnboardingScreenState._defaultSpace),
      child: Column(
        children: [
          Image.asset(
            image,
            height: screenHeight * 0.8,
            width: screenWidth * 0.6,
          ),
          Text(
            title,
            style: Theme.of(context).textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: _OnboardingScreenState._spaceBtwItems),
          Text(
            subTitle,
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
