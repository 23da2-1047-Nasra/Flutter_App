import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/saved_card.dart';
import '../services/user_profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/payment/card_input.dart';

class BankAccountScreen extends StatefulWidget {
  const BankAccountScreen({super.key});

  @override
  State<BankAccountScreen> createState() => _BankAccountScreenState();
}

class _BankAccountScreenState extends State<BankAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  CardInputValue _value = const CardInputValue(
    brand: 'visa',
    cardNumber: '',
    expiryDate: '',
    cvc: '',
  );
  bool _saving = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final svc = context.read<UserProfileService>();
    await svc.addCard(
      brand: _value.brand,
      cardNumber: _value.cardNumber.trim(),
      expiryDate: _value.expiryDate.trim(),
      cvc: _value.cvc.trim(),
      makeSelected: true,
    );
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Card saved')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : const Color(0xFFF2F2F7);
    final primary = isDark ? Colors.white : Colors.black87;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.darkBackground : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: primary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Bank Account',
          style: TextStyle(
            color: primary,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Text(
              'Add your cards for fast checkout. Saved cards will appear below.',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText,
              ),
            ),
            const SizedBox(height: 20),
            CardInput(
              initialBrand: 'visa',
              enabled: !_saving,
              onChanged: (v) => setState(() => _value = v),
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accentBlue,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _saving
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save'),
            ),
            const SizedBox(height: 18),
            Text(
              'Saved cards',
              style: TextStyle(
                color: primary,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 10),
            StreamBuilder<List<SavedCard>>(
              stream: context.read<UserProfileService>().watchCards(),
              builder: (context, snapshot) {
                final list = snapshot.data ?? const <SavedCard>[];
                if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(18),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (list.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Text(
                      'No cards saved yet.',
                      style: TextStyle(color: isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText),
                    ),
                  );
                }
                final p = context.watch<UserProfileService>().profile;
                return Column(
                  children: list.map((c) {
                    final selected = c.id == (p?.selectedCardId ?? '');
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _SavedCardTile(card: c, isDark: isDark, selected: selected),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedCardTile extends StatelessWidget {
  final SavedCard card;
  final bool isDark;
  final bool selected;

  const _SavedCardTile({
    required this.card,
    required this.isDark,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    final surface = isDark ? AppColors.darkSurface : Colors.white;
    final border = isDark ? Colors.white12 : const Color(0xFFE5E5E5);
    final primary = isDark ? Colors.white : Colors.black87;
    final secondary = isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;
    final brandLabel = card.brand == 'mastercard' ? 'MasterCard' : 'Visa';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? AppColors.accentBlue : border,
          width: selected ? 1.6 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.accentBlue.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
            ),
            alignment: Alignment.center,
            child: Text(
              brandLabel,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: AppColors.accentBlue,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  card.masked,
                  style: TextStyle(
                    color: primary,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Expiry ${card.expiryDate}',
                  style: TextStyle(color: secondary, fontSize: 12.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Icon(
            selected ? Icons.check_circle : Icons.circle_outlined,
            color: selected ? AppColors.accentBlue : secondary,
          ),
        ],
      ),
    );
  }
}
