import 'package:flutter/material.dart';

/// Official multicolor Google "G" asset (branding-compliant).
class GoogleLogoImage extends StatelessWidget {
  final double size;

  const GoogleLogoImage({super.key, this.size = 22});

  static const String assetPath = 'assets/images/social/google_logo.png';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (context, error, stackTrace) {
        return Icon(Icons.g_mobiledata_rounded, size: size + 4);
      },
    );
  }
}
