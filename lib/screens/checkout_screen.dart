import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/cart_item.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';
import '../services/currency_service.dart';
import '../services/user_profile_service.dart';
import '../theme/app_theme.dart';
import '../models/saved_address.dart';
import '../models/saved_card.dart';
import '../constants/payment_assets.dart';
import '../widgets/payment/card_input.dart';
import '../widgets/payment/payment_method_icon.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _promoController = TextEditingController();
  bool _promoActive = false;
  bool _isProcessing = false;
  String _paymentMethod = 'cash_on_delivery';
  CardInputValue _cardValue = const CardInputValue(
    brand: 'visa',
    cardNumber: '',
    expiryDate: '',
    cvc: '',
  );

  static const double _shippingFee = 5.0;
  static const double _taxRate = 0.10;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await context.read<CartService>().loadCart();
      if (!mounted) return;
      final p = context.read<UserProfileService>().profile;
      if (p == null) return;
      setState(() {
        _paymentMethod = (p.selectedPaymentMethod.isNotEmpty)
            ? p.selectedPaymentMethod
            : 'cash_on_delivery';
      });
    });
  }

  @override
  void dispose() {
    _promoController.dispose();
    super.dispose();
  }

  void _applyPromo() {
    final code = _promoController.text.trim().toUpperCase();
    if (code == 'SAVE10') {
      setState(() => _promoActive = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Promo applied: 10% off')),
      );
    } else if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a promo code')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid promo code')),
      );
    }
  }

  Future<void> _pickPayment(UserProfileService profileSvc) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: _PaymentMethodSheet(
          selected: _paymentMethod,
          onSelected: (v) => Navigator.pop(ctx, v),
        ),
      ),
    );
    if (choice == null) return;

    if (choice == 'cash_on_delivery') {
      await profileSvc.setSelectedPaymentMethod('cash_on_delivery');
      if (!mounted) return;
      setState(() => _paymentMethod = 'cash_on_delivery');
      return;
    }

    // Visa/MasterCard: show card chooser + input
    await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        final formKey = GlobalKey<FormState>();
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final primary = isDark ? Colors.white : Colors.black87;
        final secondary =
            isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              10,
              16,
              16 + MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: (isDark ? Colors.white24 : Colors.black12),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      choice == 'visa' ? 'Visa Card' : 'MasterCard',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: primary,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, null),
                      child: const Text(
                        'Close',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.accentBlue,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Form(
                  key: formKey,
                  child: CardInput(
                    initialBrand: choice,
                    onChanged: (v) => _cardValue = v,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final id = await profileSvc.addCard(
                        brand: choice,
                        cardNumber: _cardValue.cardNumber.trim(),
                        expiryDate: _cardValue.expiryDate.trim(),
                        cvc: _cardValue.cvc.trim(),
                        makeSelected: true,
                      );
                      if (ctx.mounted) Navigator.pop(ctx, id);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accentBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Save card & use'),
                  ),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Saved cards',
                    style: TextStyle(
                      color: primary,
                      fontWeight: FontWeight.w900,
                      fontSize: 15.5,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                StreamBuilder<List<SavedCard>>(
                  stream: profileSvc.watchCards(),
                  builder: (context, snap) {
                    final list = (snap.data ?? const <SavedCard>[])
                        .where((c) => c.brand == choice)
                        .toList();
                    if (snap.connectionState == ConnectionState.waiting &&
                        !snap.hasData) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (list.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'No saved $choice cards yet.',
                          style: TextStyle(color: secondary),
                        ),
                      );
                    }
                    final p = profileSvc.profile;
                    return Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final c = list[i];
                          final selected = c.id == (p?.selectedCardId ?? '');
                          return ListTile(
                            onTap: () async {
                              await profileSvc.setSelectedCard(
                                cardId: c.id,
                                paymentMethod: choice,
                              );
                              if (ctx.mounted) Navigator.pop(ctx, c.id);
                            },
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: selected
                                    ? AppColors.accentBlue
                                    : (isDark
                                        ? Colors.white12
                                        : const Color(0xFFE5E5E5)),
                                width: selected ? 1.6 : 1,
                              ),
                            ),
                            tileColor: isDark ? AppColors.darkSurface : Colors.white,
                            leading: Icon(
                              selected
                                  ? Icons.check_circle
                                  : Icons.circle_outlined,
                              color: selected
                                  ? AppColors.accentBlue
                                  : secondary,
                            ),
                            title: Text(
                              c.masked,
                              style: TextStyle(
                                color: primary,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.3,
                              ),
                            ),
                            subtitle: Text(
                              'Expiry ${c.expiryDate}',
                              style: TextStyle(color: secondary),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted) return;
    setState(() => _paymentMethod = choice);
  }

  Future<void> _pickAddress(UserProfileService profileSvc, AuthService auth) async {
    final p = profileSvc.profile;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final card = isDark ? AppColors.darkSurface : Colors.white;
        final border = isDark ? Colors.white12 : const Color(0xFFE5E5E5);
        final primary = isDark ? Colors.white : Colors.black87;
        final secondary =
            isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: (isDark ? Colors.white24 : Colors.black12),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      'Select Address',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: primary,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushNamed('/profile');
                        Navigator.pop(ctx);
                      },
                      child: const Text(
                        'Manage',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.accentBlue,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                StreamBuilder<List<SavedAddress>>(
                  stream: profileSvc.watchAddresses(),
                  builder: (context, snapshot) {
                    final list = snapshot.data ?? const <SavedAddress>[];
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (list.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(18),
                        child: Text(
                          'No saved addresses yet. Tap Manage to add one.',
                          style: TextStyle(color: secondary),
                          textAlign: TextAlign.center,
                        ),
                      );
                    }
                    return Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final a = list[i];
                          final selected = a.id == (p?.defaultAddressId ?? '');
                          return Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () async {
                                await profileSvc.setDefaultAddress(a.id);
                                if (ctx.mounted) Navigator.pop(ctx);
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  color: card,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.accentBlue
                                        : border,
                                    width: selected ? 1.6 : 1,
                                  ),
                                ),
                                padding: const EdgeInsets.fromLTRB(
                                    14, 12, 14, 12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      selected
                                          ? Icons.check_circle
                                          : Icons.circle_outlined,
                                      color: selected
                                          ? AppColors.accentBlue
                                          : secondary,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            a.name.isNotEmpty
                                                ? a.name
                                                : (p?.fullName.isNotEmpty ==
                                                        true
                                                    ? p!.fullName
                                                    : auth.userDisplayName),
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: primary,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              const Icon(Icons.phone,
                                                  color: Colors.grey, size: 16),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  a.phone.isNotEmpty
                                                      ? a.phone
                                                      : (p?.phone ?? '—'),
                                                  style: TextStyle(
                                                    color: secondary,
                                                    fontSize: 13.5,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Icon(
                                                  Icons.location_history,
                                                  color: Colors.grey,
                                                  size: 16),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  a.formattedLine,
                                                  style: TextStyle(
                                                    color: secondary,
                                                    fontSize: 13.5,
                                                    height: 1.35,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _processCheckout(
    CartService cart,
    AuthService auth,
    UserProfileService profileSvc,
  ) async {
    final p = profileSvc.profile;
    if (p == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Loading profile… try again.')),
      );
      return;
    }
    final a = p.address;
    if (a.street.isEmpty ||
        a.city.isEmpty ||
        a.state.isEmpty ||
        a.postalCode.isEmpty ||
        p.phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a full shipping address and phone in My Addresses first.'),
        ),
      );
      return;
    }

    if (cart.items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your cart is empty')),
      );
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final shippingAddress =
          '${p.fullName.isNotEmpty ? p.fullName : auth.userDisplayName}\n'
          '${p.phone}\n'
          '${a.street}, ${a.city}, ${a.state} ${a.postalCode}';

      final promo =
          _promoActive ? _promoController.text.trim().toUpperCase() : null;

      final orderId = await cart.checkout(
        shippingAddress,
        paymentMethod: _paymentMethod,
        shippingFee: _shippingFee,
        taxRate: _taxRate,
        promoCode: promo,
        subtotalDiscountRate: _promoActive ? 0.10 : 0,
      );

      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil(
          '/order-success',
          (route) => false,
          arguments: orderId,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Checkout failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : const Color(0xFFF2F2F7);
    final card = isDark ? AppColors.darkSurface : Colors.white;
    final primary = isDark ? Colors.white : Colors.black87;
    final secondary = isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;

    final cart = context.watch<CartService>();
    final auth = context.watch<AuthService>();
    final profileSvc = context.watch<UserProfileService>();
    final currency = context.watch<CurrencyService>();
    final p = profileSvc.profile;

    final rawSubtotal = cart.totalAmount;
    final subtotal = rawSubtotal * (1 - (_promoActive ? 0.10 : 0));
    final tax = double.parse((subtotal * _taxRate).toStringAsFixed(2));
    final total = double.parse((subtotal + _shippingFee + tax).toStringAsFixed(2));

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
          'Order Review',
          style: TextStyle(
            color: primary,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: cart.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              children: [
                if (cart.items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      'Your cart is empty.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: secondary),
                    ),
                  )
                else
                  ...cart.items.map(
                    (item) => _LineItemCard(
                      item: item,
                      card: card,
                      isDark: isDark,
                      currency: currency,
                    ),
                  ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark ? Colors.white12 : const Color(0xFFE5E5E5),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _promoController,
                          decoration: const InputDecoration(
                            hintText: 'Have a promo code? Enter here',
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _applyPromo,
                        child: const Text(
                          'Apply',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.accentBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _BillingContainer(
                  card: card,
                  isDark: isDark,
                  primary: primary,
                  secondary: secondary,
                  currency: currency,
                  paymentMethod: _paymentMethod,
                  onChangePayment: () => _pickPayment(profileSvc),
                  onChangeAddress: () => _pickAddress(profileSvc, auth),
                  profileName: p?.fullName.isNotEmpty == true
                      ? p!.fullName
                      : auth.userDisplayName,
                  phone: p?.phone ?? '',
                  addressLine: p == null
                      ? 'Loading…'
                      : (p.address.street.isEmpty
                          ? 'Add address in My Addresses'
                          : '${p.address.street}, ${p.address.city}, ${p.address.state} ${p.address.postalCode}'),
                  subtotal: subtotal,
                  shipping: _shippingFee,
                  tax: tax,
                  total: total,
                  promoActive: _promoActive,
                ),
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton(
            onPressed: cart.items.isEmpty || _isProcessing
                ? null
                : () => _processCheckout(cart, auth, profileSvc),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accentBlue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _isProcessing
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    'Checkout  ${currency.format(total)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _LineItemCard extends StatelessWidget {
  const _LineItemCard({
    required this.item,
    required this.card,
    required this.isDark,
    required this.currency,
  });

  final CartItem item;
  final Color card;
  final bool isDark;
  final CurrencyService currency;

  @override
  Widget build(BuildContext context) {
    final secondary =
        isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE8E8E8),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: CachedNetworkImage(
              imageUrl: item.imageUrl,
              width: 64,
              height: 64,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                width: 64,
                height: 64,
                color: Colors.grey.shade200,
              ),
              errorWidget: (_, __, ___) => Container(
                width: 64,
                height: 64,
                color: Colors.grey.shade200,
                child: const Icon(Icons.image_not_supported),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: secondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.verified_rounded,
                        size: 16, color: AppColors.accentBlue),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Qty ${item.quantity} · ${currency.format(item.price)}',
                  style: TextStyle(fontSize: 13, color: secondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BillingContainer extends StatelessWidget {
  const _BillingContainer({
    required this.card,
    required this.isDark,
    required this.primary,
    required this.secondary,
    required this.currency,
    required this.paymentMethod,
    required this.onChangePayment,
    required this.onChangeAddress,
    required this.profileName,
    required this.phone,
    required this.addressLine,
    required this.subtotal,
    required this.shipping,
    required this.tax,
    required this.total,
    required this.promoActive,
  });

  final Color card;
  final bool isDark;
  final Color primary;
  final Color secondary;
  final CurrencyService currency;
  final String paymentMethod;
  final VoidCallback onChangePayment;
  final VoidCallback onChangeAddress;
  final String profileName;
  final String phone;
  final String addressLine;
  final double subtotal;
  final double shipping;
  final double tax;
  final double total;
  final bool promoActive;

  @override
  Widget build(BuildContext context) {
    final borderColor = isDark ? Colors.white12 : const Color(0xFFE5E5E5);

    Widget sumRow(String label, String value, {bool strong = false}) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: secondary, fontSize: 14)),
          Text(
            value,
            style: TextStyle(
              color: primary,
              fontSize: strong ? 16 : 14,
              fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          sumRow('Subtotal', currency.format(subtotal)),
          const SizedBox(height: 10),
          sumRow('Shipping Fee', currency.format(shipping)),
          if (promoActive) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Promo',
                  style: TextStyle(color: secondary, fontSize: 14),
                ),
                const Text(
                  '−10%',
                  style: TextStyle(
                    color: AppColors.accentBlue,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          sumRow('Tax Fee', currency.format(tax)),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),
          sumRow('Order Total', currency.format(total), strong: true),
          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 18),
          _SectionHeader(
            title: 'Payment Method',
            action: 'Change',
            isDark: isDark,
            primary: primary,
            onAction: onChangePayment,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              PaymentMethodIcon(paymentMethod: paymentMethod),
              const SizedBox(width: 12),
              Text(
                PaymentAssets.labelForMethod(paymentMethod),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 18),
          _SectionHeader(
            title: 'Shipping Address',
            action: 'Change',
            isDark: isDark,
            primary: primary,
            onAction: onChangeAddress,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              profileName,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15.5,
                color: primary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.phone, color: Colors.grey, size: 16),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  phone.isNotEmpty ? phone : '—',
                  style:
                      TextStyle(color: secondary, fontSize: 13.5, height: 1.25),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_history, color: Colors.grey, size: 16),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  addressLine,
                  style: TextStyle(
                    color: secondary,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.action,
    required this.isDark,
    required this.primary,
    required this.onAction,
  });

  final String title;
  final String action;
  final bool isDark;
  final Color primary;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: primary,
          ),
        ),
        TextButton(
          onPressed: onAction,
          child: Text(
            action,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.accentBlue,
            ),
          ),
        ),
      ],
    );
  }
}

class _PaymentMethodSheet extends StatelessWidget {
  const _PaymentMethodSheet({
    required this.selected,
    required this.onSelected,
  });

  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = isDark ? AppColors.darkSurface : Colors.white;
    final border = isDark ? Colors.white12 : const Color(0xFFE5E5E5);
    final primary = isDark ? Colors.white : Colors.black87;
    final secondary =
        isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;

    Widget row({
      required String value,
      required String label,
    }) {
      final isSelected = value == selected;
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onSelected(value),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? AppColors.accentBlue : border,
                width: isSelected ? 1.6 : 1,
              ),
            ),
            child: Row(
              children: [
                PaymentMethodIcon(paymentMethod: value),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                ),
                if (isSelected)
                  const Icon(Icons.check_circle, color: AppColors.accentBlue)
                else
                  Icon(Icons.circle_outlined, color: secondary, size: 20),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: (isDark ? Colors.white24 : Colors.black12),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Payment Method',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: primary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          row(
            value: 'cash_on_delivery',
            label: 'Cash on Delivery',
          ),
          const SizedBox(height: 10),
          row(
            value: 'visa',
            label: 'Visa Card',
          ),
          const SizedBox(height: 10),
          row(
            value: 'mastercard',
            label: 'MasterCard',
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}
