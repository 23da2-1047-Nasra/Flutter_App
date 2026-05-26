import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class CardInputValue {
  final String brand; // visa | mastercard
  final String cardNumber;
  final String expiryDate; // MM/YY
  final String cvc;

  const CardInputValue({
    required this.brand,
    required this.cardNumber,
    required this.expiryDate,
    required this.cvc,
  });
}

class CardInput extends StatefulWidget {
  final String initialBrand;
  final void Function(CardInputValue value) onChanged;
  final bool enabled;

  const CardInput({
    super.key,
    required this.initialBrand,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  State<CardInput> createState() => _CardInputState();
}

class _CardInputState extends State<CardInput> {
  late final TextEditingController _number;
  late final TextEditingController _expiry;
  late final TextEditingController _cvc;
  String _brand = 'visa';

  @override
  void initState() {
    super.initState();
    _brand = widget.initialBrand;
    _number = TextEditingController();
    _expiry = TextEditingController();
    _cvc = TextEditingController();
    _number.addListener(_emit);
    _expiry.addListener(_emit);
    _cvc.addListener(_emit);
    WidgetsBinding.instance.addPostFrameCallback((_) => _emit());
  }

  @override
  void dispose() {
    _number.dispose();
    _expiry.dispose();
    _cvc.dispose();
    super.dispose();
  }

  void _emit() {
    widget.onChanged(
      CardInputValue(
        brand: _brand,
        cardNumber: _number.text,
        expiryDate: _expiry.text,
        cvc: _cvc.text,
      ),
    );
  }

  String _maskedPreview(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    final last4 = digits.length <= 4 ? digits : digits.substring(digits.length - 4);
    return last4.isEmpty ? '•••• •••• •••• ••••' : '•••• •••• •••• $last4';
  }

  Color _brandColor() {
    if (_brand == 'mastercard') return const Color(0xFFEF4444);
    return const Color(0xFF2563EB); // visa blue
  }

  String _brandLabel() => _brand == 'mastercard' ? 'MasterCard' : 'VISA';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : Colors.white;
    final primary = isDark ? Colors.white : Colors.black87;
    final secondary =
        isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;
    final border = isDark ? Colors.white12 : const Color(0xFFE5E5E5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 200,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _brandColor().withValues(alpha: 0.95),
                (isDark ? const Color(0xFF0F172A) : const Color(0xFF111827))
                    .withValues(alpha: 0.92),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.18),
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    _brandLabel(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    width: 34,
                    height: 26,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.credit_card_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                _maskedPreview(_number.text),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _miniField(label: 'Expiry', value: _expiry.text.isEmpty ? 'MM/YY' : _expiry.text),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _miniField(label: 'CVC', value: _cvc.text.isEmpty ? '•••' : '•••'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _brandPill(
                label: 'Visa',
                selected: _brand == 'visa',
                onTap: widget.enabled
                    ? () => setState(() {
                          _brand = 'visa';
                          _emit();
                        })
                    : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _brandPill(
                label: 'MasterCard',
                selected: _brand == 'mastercard',
                onTap: widget.enabled
                    ? () => setState(() {
                          _brand = 'mastercard';
                          _emit();
                        })
                    : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _number,
          enabled: widget.enabled,
          keyboardType: TextInputType.number,
          validator: (v) {
            final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
            if (digits.length < 12) return 'Enter a valid card number';
            return null;
          },
          style: TextStyle(color: primary),
          decoration: InputDecoration(
            labelText: 'Card Number',
            hintText: '1234 5678 9012 3456',
            filled: true,
            fillColor: surface,
            prefixIcon: const Icon(Icons.numbers_rounded),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: border),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _expiry,
                enabled: widget.enabled,
                keyboardType: TextInputType.number,
                validator: (v) {
                  final s = (v ?? '').trim();
                  if (!RegExp(r'^\d{2}/\d{2}$').hasMatch(s)) {
                    return 'Use MM/YY';
                  }
                  return null;
                },
                style: TextStyle(color: primary),
                decoration: InputDecoration(
                  labelText: 'Expiry Date',
                  hintText: 'MM/YY',
                  filled: true,
                  fillColor: surface,
                  prefixIcon: const Icon(Icons.date_range_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: border),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _cvc,
                enabled: widget.enabled,
                keyboardType: TextInputType.number,
                validator: (v) {
                  final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                  if (digits.length < 3) return 'CVC';
                  return null;
                },
                style: TextStyle(color: primary),
                decoration: InputDecoration(
                  labelText: 'CVC',
                  hintText: '123',
                  helperText: ' ',
                  filled: true,
                  fillColor: surface,
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: border),
                  ),
                ),
              ),
            ),
          ],
        ),
        Text(
          'Your card will be saved to your profile.',
          style: TextStyle(color: secondary, fontSize: 12.5, height: 1.35),
        ),
      ],
    );
  }

  Widget _miniField({required String label, required String value}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _brandPill({
    required String label,
    required bool selected,
    required VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: selected ? AppColors.accentBlue.withValues(alpha: 0.14) : null,
            border: Border.all(
              color: selected ? AppColors.accentBlue : const Color(0xFFE5E5E5),
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: selected ? AppColors.accentBlue : Colors.grey.shade700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

