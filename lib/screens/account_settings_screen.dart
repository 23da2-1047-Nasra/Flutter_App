import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';
import '../services/theme_mode_service.dart';
import '../services/user_profile_service.dart';
import '../theme/app_theme.dart';
import 'bank_account_screen.dart';
import 'coupons_screen.dart';
import 'profile_edit_screen.dart';
import 'address_list_screen.dart';

/// Account / Settings hub: blue header, grouped rows (Firestore-backed).
class AccountSettingsScreen extends StatelessWidget {
  const AccountSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final profileSvc = context.watch<UserProfileService>();
    final auth = context.watch<AuthService>();
    final p = profileSvc.profile;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          _Header(
            isDark: isDark,
            profile: p,
            authEmail: auth.user?.email ?? '',
            onEdit: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileEditScreen()),
              );
            },
            onDeletePhoto: p != null && p.profilePictureUrl.isNotEmpty
                ? () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Remove profile picture?'),
                        content: const Text(
                          'This removes the photo from your account and from Firebase Storage.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.danger,
                            ),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    );
                    if (ok != true || !context.mounted) return;
                    try {
                      await profileSvc.clearProfilePicture();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Profile picture removed'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Could not remove: $e'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    }
                  }
                : null,
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(22),
              ),
              child: Container(
                color: isDark ? AppColors.darkBackground : Colors.white,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(0, 8, 0, 110),
                  children: [
                    _sectionLabel('Account Settings', isDark),
                    _settingsTile(
                      context,
                      icon: Icons.home_outlined,
                      title: 'My Addresses',
                      subtitle: 'Set shopping delivery address',
                      isDark: isDark,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AddressListScreen(),
                          ),
                        );
                      },
                    ),
                    _settingsTile(
                      context,
                      icon: Icons.shopping_cart_outlined,
                      title: 'My Cart',
                      subtitle: 'Add, remove products and move to checkout',
                      isDark: isDark,
                      onTap: () => Navigator.of(context).pushNamed('/cart'),
                    ),
                    _settingsTile(
                      context,
                      icon: Icons.shopping_bag_outlined,
                      title: 'My Orders',
                      subtitle: 'In-progress and Completed Orders',
                      isDark: isDark,
                      onTap: () => Navigator.of(context).pushNamed('/orders'),
                    ),
                    _settingsTile(
                      context,
                      icon: Icons.account_balance_outlined,
                      title: 'Bank Account',
                      subtitle: 'Withdraw balance to registered bank account',
                      isDark: isDark,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const BankAccountScreen(),
                          ),
                        );
                      },
                    ),
                    _settingsTile(
                      context,
                      icon: Icons.local_offer_outlined,
                      title: 'My Coupons',
                      subtitle: 'List of all the discounted coupons',
                      isDark: isDark,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CouponsScreen(),
                          ),
                        );
                      },
                    ),
                    _settingsTile(
                      context,
                      icon: Icons.notifications_outlined,
                      title: 'Notifications',
                      subtitle: 'Set any kind of notification message',
                      isDark: isDark,
                      tappable: false,
                      trailing: Switch.adaptive(
                        value: p?.notificationsEnabled ?? true,
                        onChanged: (v) => profileSvc.setNotificationsEnabled(v),
                      ),
                      onTap: () {},
                    ),
                    _settingsTile(
                      context,
                      icon: Icons.verified_user_outlined,
                      title: 'Account Privacy',
                      subtitle: 'Manage data usage and connected accounts',
                      isDark: isDark,
                      tappable: false,
                      trailing: Switch.adaptive(
                        value: p?.accountPrivacyAnalytics ?? true,
                        onChanged: (v) =>
                            profileSvc.setAccountPrivacyAnalytics(v),
                      ),
                      onTap: () {},
                    ),
                    const SizedBox(height: 12),
                    _sectionLabel('Profile settings', isDark),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Appearance',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Light, dark, or match your device. Synced with your account.',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.35,
                              color: isDark
                                  ? AppColors.darkSecondaryText
                                  : AppColors.lightSecondaryText,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Consumer<ThemeModeService>(
                            builder: (context, themeSvc, _) {
                              final current = switch (themeSvc.themeMode) {
                                ThemeMode.light => 'light',
                                ThemeMode.dark => 'dark',
                                ThemeMode.system => 'light',
                              };
                              return SegmentedButton<String>(
                                segments: const [
                                  ButtonSegment<String>(
                                    value: 'light',
                                    label: Text('Light'),
                                    icon: Icon(
                                      Icons.light_mode_outlined,
                                      size: 18,
                                    ),
                                  ),
                                  ButtonSegment<String>(
                                    value: 'dark',
                                    label: Text('Dark'),
                                    icon: Icon(
                                      Icons.dark_mode_outlined,
                                      size: 18,
                                    ),
                                  ),
                                ],
                                selected: {current},
                                onSelectionChanged: (selection) async {
                                  final v = selection.first;
                                  final mode = switch (v) {
                                    'light' => ThemeMode.light,
                                    'dark' => ThemeMode.dark,
                                    _ => ThemeMode.light,
                                  };
                                  await themeSvc.setThemeMode(mode);
                                  if (context.mounted && auth.user != null) {
                                    await profileSvc.updateAppTheme(v);
                                  }
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _confirmLogout(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            side: const BorderSide(color: Color(0xFFFFE0E0)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.logout_rounded, size: 22),
                          label: const Text(
                            'Logout',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Sign out and return to the login screen?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final auth = Provider.of<AuthService>(context, listen: false);
    final cart = Provider.of<CartService>(context, listen: false);
    await auth.signOut();
    if (!context.mounted) return;
    await cart.loadCart();
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
      '/login',
      (r) => false,
    );
  }

  static Widget _sectionLabel(String t, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          t,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: isDark ? Colors.white : Colors.black,
          ),
        ),
      ),
    );
  }

  static Widget _settingsTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDark,
    required VoidCallback onTap,
    Widget? trailing,
    bool tappable = true,
  }) {
    final border = Border(
      bottom: BorderSide(
        color: isDark ? Colors.white12 : const Color(0xFFE8E8E8),
      ),
    );
    final row = Container(
      decoration: BoxDecoration(border: border),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.accentBlue, size: 26),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: isDark
                        ? AppColors.darkSecondaryText
                        : AppColors.lightSecondaryText,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
    if (!tappable) return row;
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}

class _Header extends StatelessWidget {
  final bool isDark;
  final UserProfile? profile;
  final String authEmail;
  final VoidCallback onEdit;
  final VoidCallback? onDeletePhoto;

  const _Header({
    required this.isDark,
    required this.profile,
    required this.authEmail,
    required this.onEdit,
    this.onDeletePhoto,
  });

  @override
  Widget build(BuildContext context) {
    final name = profile?.fullName.isNotEmpty == true
        ? profile!.fullName
        : 'Account';
    final email = profile?.email.isNotEmpty == true
        ? profile!.email
        : authEmail;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.accentBlue,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(22),
          bottomRight: Radius.circular(22),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Account',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.95),
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  SizedBox(
                    width: 56,
                    height: 56,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: Colors.white24,
                          key: ValueKey<String>(profile?.profilePictureUrl ?? ''),
                          backgroundImage:
                              profile?.profilePictureUrl.isNotEmpty == true
                              ? CachedNetworkImageProvider(
                                  profile!.profilePictureUrl,
                                )
                              : null,
                          child: profile?.profilePictureUrl.isEmpty != false
                              ? Text(
                                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                  ),
                                )
                              : null,
                        ),
                        if (onDeletePhoto != null)
                          Positioned(
                            right: -4,
                            bottom: -4,
                            child: Material(
                              color: Colors.white,
                              shape: const CircleBorder(),
                              elevation: 2,
                              child: IconButton(
                                tooltip: 'Remove photo',
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: Colors.red.shade700,
                                ),
                                onPressed: onDeletePhoto,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          email,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white24,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 22),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
