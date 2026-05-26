import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/theme_mode_service.dart';
import '../services/user_profile_service.dart';

/// Applies `users/{uid}.appTheme` when the profile snapshot updates (after login / remote changes).
class ProfileThemeSync extends StatefulWidget {
  final Widget child;

  const ProfileThemeSync({super.key, required this.child});

  @override
  State<ProfileThemeSync> createState() => _ProfileThemeSyncState();
}

class _ProfileThemeSyncState extends State<ProfileThemeSync> {
  String? _appliedForUid;
  String? _lastPref;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<UserProfileService>().profile;
    final uid = profile?.uid;
    final pref = profile?.appTheme;

    if (uid != null &&
        pref != null &&
        pref.isNotEmpty &&
        (uid != _appliedForUid || pref != _lastPref)) {
      _appliedForUid = uid;
      _lastPref = pref;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<ThemeModeService>().applyFromFirestore(pref);
      });
    }

    if (uid == null) {
      _appliedForUid = null;
      _lastPref = null;
    }

    return widget.child;
  }
}
