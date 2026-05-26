import 'package:flutter/material.dart';

class AppLogoImage extends StatelessWidget {
  const AppLogoImage({
    super.key,
    this.size = 92,
    this.assetPath = 'assets/images/app_logo/lo.png',
    this.radius = 22,
  });

  final double size;
  final String assetPath;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(
        assetPath,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(radius),
            ),
            child: const Icon(Icons.image_not_supported_outlined, size: 30),
          );
        },
      ),
    );
  }
}
