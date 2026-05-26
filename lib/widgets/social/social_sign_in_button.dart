import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'google_logo_image.dart';

/// Circular social sign-in control used on login / register.
class SocialSignInButton extends StatelessWidget {
  final VoidCallback? onTap;
  final SocialProvider provider;

  const SocialSignInButton({
    super.key,
    required this.provider,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.white,
      shape: const CircleBorder(side: BorderSide(color: Color(0xFFE5E7EB))),
      elevation: isDark ? 0 : 1.5,
      shadowColor: Colors.black12,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 56,
          height: 56,
          child: Center(child: _icon()),
        ),
      ),
    );
  }

  Widget _icon() {
    switch (provider) {
      case SocialProvider.google:
        return const GoogleLogoImage(size: 24);
      case SocialProvider.github:
        return const FaIcon(
          FontAwesomeIcons.github,
          color: Color(0xFF24292F),
          size: 24,
        );
    }
  }
}

enum SocialProvider { google, github }
