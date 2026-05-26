import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../models/saved_address.dart';
import '../services/user_profile_service.dart';
import '../theme/app_theme.dart';

class AddNewAddressScreen extends StatefulWidget {
  final SavedAddress? addressToEdit;

  const AddNewAddressScreen({super.key, this.addressToEdit});

  const AddNewAddressScreen.edit({super.key, required SavedAddress this.addressToEdit});

  @override
  State<AddNewAddressScreen> createState() => _AddNewAddressScreenState();
}

class _AddNewAddressScreenState extends State<AddNewAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _street;
  late final TextEditingController _postal;
  late final TextEditingController _city;
  late final TextEditingController _state;
  late final TextEditingController _country;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _phone = TextEditingController();
    _street = TextEditingController();
    _postal = TextEditingController();
    _city = TextEditingController();
    _state = TextEditingController();
    _country = TextEditingController();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final editing = widget.addressToEdit;
      if (editing != null) {
        _name.text = editing.name;
        _phone.text = editing.phone;
        _street.text = editing.address.street;
        _postal.text = editing.address.postalCode;
        _city.text = editing.address.city;
        _state.text = editing.address.state;
        _country.text = editing.address.country;
        return;
      }

      final p = context.read<UserProfileService>().profile;
      if (p == null) return;
      _name.text = p.fullName;
      _phone.text = p.phone;
      _street.text = p.address.street;
      _postal.text = p.address.postalCode;
      _city.text = p.address.city;
      _state.text = p.address.state;
      _country.text = p.address.country;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _street.dispose();
    _postal.dispose();
    _city.dispose();
    _state.dispose();
    _country.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final svc = context.read<UserProfileService>();

    final fullName = _name.text.trim();
    final phone = _phone.text.trim();
    final nextAddress = AddressDetails(
      street: _street.text.trim(),
      city: _city.text.trim(),
      state: _state.text.trim(),
      postalCode: _postal.text.trim(),
      country: _country.text.trim(),
    );

    if (fullName.isNotEmpty) await svc.updateFullName(fullName);
    await svc.updatePhone(phone);
    final editing = widget.addressToEdit;
    if (editing != null) {
      await svc.updateAddress(
        addressId: editing.id,
        name: fullName,
        phone: phone,
        address: nextAddress,
      );
    } else {
      await svc.addAddress(
        name: fullName,
        phone: phone,
        address: nextAddress,
        makeDefault: true,
      );
    }

    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(editing != null ? 'Address updated' : 'Address saved'),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : const Color(0xFFF2F2F7);
    final primary = isDark ? Colors.white : Colors.black87;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: primary, size: 20),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          widget.addressToEdit != null ? 'Edit Address' : 'Add New Address',
          style: TextStyle(
            color: primary,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _name,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.person_outline),
                    labelText: 'Name',
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.phone_iphone_outlined),
                    labelText: 'Phone Number',
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _street,
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.apartment_outlined),
                          labelText: 'Street',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _postal,
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.qr_code_2_outlined),
                          labelText: 'Postal Code',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _city,
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.location_city_outlined),
                          labelText: 'City',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _state,
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.map_outlined),
                          labelText: 'State',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _country,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.public_outlined),
                    labelText: 'Country',
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accentBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _saving
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : Text(widget.addressToEdit != null ? 'Save Changes' : 'Save'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

