import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/saved_address.dart';
import '../services/user_profile_service.dart';
import '../theme/app_theme.dart';
import 'add_new_address_screen.dart';

class AddressListScreen extends StatefulWidget {
  const AddressListScreen({super.key});

  @override
  State<AddressListScreen> createState() => _AddressListScreenState();
}

class _AddressListScreenState extends State<AddressListScreen> {
  Future<void> _openEdit(BuildContext context, SavedAddress a) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AddNewAddressScreen.edit(addressToEdit: a)),
    );
    if (changed == true && context.mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : const Color(0xFFF2F2F7);
    final secondary = isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;

    final profileSvc = context.watch<UserProfileService>();
    final p = profileSvc.profile;

    return Scaffold(
      backgroundColor: bg,
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.accentBlue,
        onPressed: () async {
          final changed = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const AddNewAddressScreen()),
          );
          // Stream updates automatically (no local state needed).
          if (changed == true && mounted) setState(() {});
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: isDark ? Colors.white : Colors.black87,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Addresses',
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black87,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: StreamBuilder<List<SavedAddress>>(
            initialData: const <SavedAddress>[],
            stream: profileSvc.watchAddresses(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'Could not load addresses.\n${snapshot.error}',
                      style: TextStyle(color: secondary),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                );
              }
              final list = snapshot.data ?? const <SavedAddress>[];
              final defaultId = p?.defaultAddressId ?? '';
              if (list.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'No address found. Tap + to add one.',
                      style: TextStyle(color: secondary),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  ...list.map(
                    (a) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _AddressTile(
                        isDark: isDark,
                        selected: a.id == defaultId,
                        name: a.name.isNotEmpty ? a.name : '—',
                        phone: a.phone.isNotEmpty ? a.phone : '—',
                        address: a.formattedLine.isNotEmpty
                            ? a.formattedLine
                            : '—',
                        onEdit: () => _openEdit(context, a),
                        onSelect: () => profileSvc.setDefaultAddress(a.id),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AddressTile extends StatelessWidget {
  final bool isDark;
  final bool selected;
  final String name;
  final String phone;
  final String address;
  final VoidCallback onEdit;
  final VoidCallback onSelect;

  const _AddressTile({
    required this.isDark,
    required this.selected,
    required this.name,
    required this.phone,
    required this.address,
    required this.onEdit,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? Colors.transparent
        : (isDark ? const Color(0xFF3A3A3C) : const Color(0xFFE0E0E0));

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? AppColors.accentBlue.withValues(alpha: 0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Stack(
            children: [
              Positioned(
                right: 4,
                top: 0,
                child: selected
                    ? Icon(
                        Icons.check_circle,
                        color: isDark ? Colors.white : Colors.black87,
                        size: 22,
                      )
                    : TextButton(
                        onPressed: onSelect,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.accentBlue,
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(44, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Select',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    phone,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText,
                      fontSize: 13,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    address,
                    softWrap: true,
                    style: TextStyle(
                      color: isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText,
                      fontSize: 13,
                      height: 1.35,
                    ),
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

