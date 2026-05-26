/// Payment method image assets (folder name matches project: `Assest`).
class PaymentAssets {
  PaymentAssets._();

  static const String visa = 'Assest/visa.png';
  static const String mastercard = 'Assest/ma.png';
  static const String cashOnDelivery = 'Assest/cod.png';

  static String forMethod(String method) {
    switch (method) {
      case 'visa':
        return visa;
      case 'mastercard':
        return mastercard;
      default:
        return cashOnDelivery;
    }
  }

  static String labelForMethod(String method) {
    switch (method) {
      case 'visa':
        return 'Visa Card';
      case 'mastercard':
        return 'MasterCard';
      default:
        return 'Cash on Delivery';
    }
  }
}
