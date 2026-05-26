import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../services/cart_service.dart';
import '../services/user_profile_service.dart';
import '../theme/app_theme.dart';
import 'change_name_screen.dart';

/// Profile / "Change Name" layout: avatar, sections, editable fields (Firestore).
class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  bool _avatarBusy = false;

  Future<void> _showChangePhotoBottomSheet(
    UserProfileService svc,
    String currentUrl,
  ) async {
    if (_avatarBusy) return;
    final openUrlDialog = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                Icons.link_rounded,
                color: Theme.of(ctx).colorScheme.primary,
              ),
              title: const Text('Set profile image from link'),
              onTap: () => Navigator.pop(ctx, true),
            ),
          ],
        ),
      ),
    );
    if (openUrlDialog == true && mounted) {
      await _editProfileImageLink(svc, currentUrl);
    }
  }

  Future<void> _editProfileImageLink(UserProfileService svc, String currentUrl) async {
    if (_avatarBusy) return;
    final c = TextEditingController(text: currentUrl);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Set profile image from link'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Saved on your user document in Firestore as profilePictureUrl. '
                'Use a direct link to an image (https://…). Leave empty and save to clear.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: c,
                maxLines: 3,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'https://…',
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _avatarBusy = true);
    try {
      await svc.updateProfilePictureFromLink(c.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              c.text.trim().isEmpty
                  ? 'Profile picture cleared'
                  : 'Image link saved to Firebase',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on FormatException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not save: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _avatarBusy = false);
    }
  }

  Future<void> _confirmDeleteAvatar(UserProfileService svc, String uid) async {
    if (uid.isEmpty || _avatarBusy) return;
    final hasRemote = svc.profile?.profilePictureUrl.isNotEmpty == true;
    if (!hasRemote) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove profile picture?'),
        content: const Text(
          'This removes the photo from your account and from Firebase Storage. '
          'You can add a new one any time.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _avatarBusy = true);
    try {
      if (hasRemote) {
        await svc.clearProfilePicture();
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile picture removed'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not remove photo: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _avatarBusy = false);
    }
  }

  Future<void> _editText({
    required String title,
    required String initial,
    required ValueChanged<String> onSave,
  }) async {
    final c = TextEditingController(text: initial);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) onSave(c.text.trim());
  }

  Future<void> _pickGender(UserProfileService svc, String current) async {
    const opts = ['Male', 'Female', 'Other', 'Prefer not to say'];
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: opts
              .map(
                (g) => ListTile(
                  title: Text(g),
                  trailing: g == current ? const Icon(Icons.check, color: AppColors.accentBlue) : null,
                  onTap: () => Navigator.pop(ctx, g),
                ),
              )
              .toList(),
        ),
      ),
    );
    if (choice != null) await svc.updateGender(choice);
  }

  Future<void> _pickDob(UserProfileService svc, DateTime? current) async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime(now.year - 25),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (d != null) await svc.updateDateOfBirth(d);
  }

  Future<void> _closeAccount(
    BuildContext context,
    UserProfileService profileSvc,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Close account'),
        content: const Text(
          'This permanently deletes your profile, cart, wishlist, and related data, '
          'then removes your login. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Close account'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    final cart = Provider.of<CartService>(context, listen: false);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Deleting account…'),
              ],
            ),
          ),
        ),
      ),
    );

    String? err;
    try {
      err = await profileSvc.permanentlyDeleteAccountData();
    } catch (e) {
      err = e.toString();
    } finally {
      if (context.mounted) {
        Navigator.of(context).pop(); // dismiss loading dialog
      }
    }

    if (err != null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    await cart.loadCart();
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
      '/login',
      (r) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final primary = isDark ? AppColors.darkPrimaryText : Colors.black;
    final secondary = isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;

    final profileSvc = context.watch<UserProfileService>();
    final auth = context.watch<AuthService>();
    final p = profileSvc.profile;
    final uid = auth.user?.uid ?? '';

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: primary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'My Profile',
          style: TextStyle(
            color: primary,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: p == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      CircleAvatar(
                        radius: 52,
                        backgroundColor: Colors.grey.shade300,
                        key: ValueKey<String>(p.profilePictureUrl),
                        backgroundImage: p.profilePictureUrl.isNotEmpty
                            ? CachedNetworkImageProvider(p.profilePictureUrl)
                            : null,
                        child: p.profilePictureUrl.isEmpty
                            ? Text(
                                (p.fullName.isNotEmpty ? p.fullName[0] : '?')
                                    .toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 40,
                                  color: Colors.white,
                                ),
                              )
                            : null,
                      ),
                      if (!_avatarBusy && p.profilePictureUrl.isNotEmpty)
                        Positioned(
                          right: -2,
                          bottom: -2,
                          child: Material(
                            color: isDark ? AppColors.darkSurface : Colors.white,
                            shape: const CircleBorder(),
                            elevation: 2,
                            child: IconButton(
                              tooltip: 'Remove profile picture',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 40,
                                minHeight: 40,
                              ),
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 22,
                                color: AppColors.danger,
                              ),
                              onPressed: uid.isEmpty
                                  ? null
                                  : () => _confirmDeleteAvatar(profileSvc, uid),
                            ),
                          ),
                        ),
                    ],
                  ),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _avatarBusy || uid.isEmpty
                          ? null
                          : () => _showChangePhotoBottomSheet(
                                profileSvc,
                                p.profilePictureUrl,
                              ),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.add_a_photo_outlined,
                              size: 20,
                              color: _avatarBusy || uid.isEmpty
                                  ? secondary.withValues(alpha: 0.5)
                                  : AppColors.accentBlue,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Change photo',
                              style: TextStyle(
                                color: _avatarBusy || uid.isEmpty
                                    ? secondary.withValues(alpha: 0.5)
                                    : AppColors.accentBlue,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _sectionTitle('Profile Information', primary),
                  _card(
                    isDark,
                    children: [
                      _row(
                        label: 'Name',
                        value: p.fullName.isNotEmpty ? p.fullName : '—',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const ChangeNameScreen(),
                            ),
                          );
                        },
                        primary: primary,
                        secondary: secondary,
                      ),
                      _divider(isDark),
                      _row(
                        label: 'Username',
                        value: p.username.isNotEmpty ? p.username : '—',
                        onTap: () => _editText(
                          title: 'Username',
                          initial: p.username,
                          onSave: profileSvc.updateUsername,
                        ),
                        primary: primary,
                        secondary: secondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _sectionTitle('Personal Information', primary),
                  _card(
                    isDark,
                    children: [
                      _row(
                        label: 'User ID',
                        value: p.publicUserId.isNotEmpty ? p.publicUserId : uid,
                        endIcon: Icons.copy_outlined,
                        onTap: () async {
                          await Clipboard.setData(
                            ClipboardData(text: p.publicUserId.isNotEmpty ? p.publicUserId : uid),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('User ID copied')),
                            );
                          }
                        },
                        primary: primary,
                        secondary: secondary,
                        showChevron: false,
                      ),
                      _divider(isDark),
                      _row(
                        label: 'E-mail',
                        value: auth.user?.email ?? p.email,
                        onTap: () {},
                        primary: primary,
                        secondary: secondary,
                        enabled: false,
                        showChevron: false,
                      ),
                      _divider(isDark),
                      _row(
                        label: 'Phone Number',
                        value: p.phone.isNotEmpty ? p.phone : '—',
                        onTap: () => _editText(
                          title: 'Phone Number',
                          initial: p.phone,
                          onSave: profileSvc.updatePhone,
                        ),
                        primary: primary,
                        secondary: secondary,
                      ),
                      _divider(isDark),
                      _row(
                        label: 'Gender',
                        value: p.gender.isNotEmpty ? p.gender : '—',
                        onTap: () => _pickGender(profileSvc, p.gender),
                        primary: primary,
                        secondary: secondary,
                      ),
                      _divider(isDark),
                      _row(
                        label: 'Date of Birth',
                        value: p.dateOfBirth != null
                            ? DateFormat('d MMM, yyyy').format(p.dateOfBirth!)
                            : '—',
                        onTap: () => _pickDob(profileSvc, p.dateOfBirth),
                        primary: primary,
                        secondary: secondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  TextButton(
                    onPressed: () => _closeAccount(context, profileSvc),
                    child: const Text(
                      'Close Account',
                      style: TextStyle(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  Widget _sectionTitle(String t, Color primary) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          t,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: primary,
          ),
        ),
      ),
    );
  }

  Widget _card(bool isDark, {required List<Widget> children}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white10 : const Color(0xFFE5E5E5),
        ),
      ),
      child: Column(children: children),
    );
  }

  Widget _divider(bool isDark) {
    return Divider(
      height: 1,
      thickness: 1,
      color: isDark ? Colors.white12 : const Color(0xFFEEEEEE),
    );
  }

  Widget _row({
    required String label,
    required String value,
    required Color primary,
    required Color secondary,
    VoidCallback? onTap,
    IconData endIcon = Icons.chevron_right_rounded,
    bool showChevron = true,
    bool enabled = true,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: primary,
                  ),
                ),
              ),
              Expanded(
                flex: 6,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Flexible(
                      child: Text(
                        value,
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: secondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (enabled && showChevron)
                      Icon(endIcon, size: 20, color: secondary)
                    else if (enabled && !showChevron)
                      Icon(endIcon, size: 20, color: secondary),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
