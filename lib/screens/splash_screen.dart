import 'dart:async' show unawaited;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/cart_service.dart';
import '../services/store_data_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_logo_image.dart';

/// Flutter splash after native window; warms cart and routes by auth + onboarding.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bg;

  @override
  void initState() {
    super.initState();
    _bg = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _goNext();
  }

  @override
  void dispose() {
    _bg.dispose();
    super.dispose();
  }

  Future<void> _goNext() async {
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;

    final prefs = await SharedPreferences.getInstance();
    final onboardingDone = prefs.getBool('onboarding_complete') ?? false;
    final user = FirebaseAuth.instance.currentUser;

    if (!onboardingDone) {
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/onboarding');
      return;
    }

    if (user != null) {
      if (!mounted) return;
      await context.read<CartService>().loadCart();
      unawaited(StoreDataService().ensureSeedData());
      if (!mounted) return;
      final email = user.email ?? '';
      if (email == 'admin@ecommerce.com') {
        Navigator.of(context).pushReplacementNamed('/admin');
      } else {
        Navigator.of(context).pushReplacementNamed('/home');
      }
      return;
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed('/login');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    return Scaffold(
      backgroundColor: bg,
      body: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _bg,
          builder: (context, _) {
            final t = Curves.easeInOut.transform(_bg.value);
          final blue = AppColors.accentBlue;
          final purple = const Color(0xFF7C3AED);
          final pink = const Color(0xFFEC4899);

          return Stack(
            fit: StackFit.expand,
            children: [
              // Animated background “aurora” blobs.
              DecoratedBox(
                decoration: BoxDecoration(
                  color: bg,
                  gradient: RadialGradient(
                    center: Alignment(-0.7 + 0.5 * t, -0.8 + 0.3 * t),
                    radius: 1.2,
                    colors: [
                      blue.withValues(alpha: isDark ? 0.18 : 0.16),
                      bg,
                    ],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.8 - 0.5 * t, -0.2 + 0.45 * t),
                    radius: 1.05,
                    colors: [
                      purple.withValues(alpha: isDark ? 0.14 : 0.12),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.2 - 0.3 * t, 1.15 - 0.55 * t),
                    radius: 1.1,
                    colors: [
                      pink.withValues(alpha: isDark ? 0.10 : 0.08),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              // Soft vignette to keep content readable.
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      bg.withValues(alpha: 0.20),
                      bg.withValues(alpha: 0.55),
                      bg.withValues(alpha: 0.85),
                    ],
                  ),
                ),
              ),

              // Center logo + loader, animated in.
              Center(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, child) => Opacity(
                    opacity: v,
                    child: Transform.scale(
                      scale: 0.92 + 0.08 * v,
                      child: child,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: (isDark ? Colors.white : Colors.black)
                              .withValues(alpha: isDark ? 0.06 : 0.03),
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                            color: (isDark ? Colors.white : Colors.black)
                                .withValues(alpha: 0.06),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black
                                  .withValues(alpha: isDark ? 0.28 : 0.10),
                              blurRadius: 28,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: const AppLogoImage(size: 132, radius: 16),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: 30,
                        height: 30,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.6,
                          color: blue.withValues(alpha: isDark ? 0.95 : 0.90),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
          },
        ),
      ),
    );
  }
}
