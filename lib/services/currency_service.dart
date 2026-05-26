import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CurrencyService extends ChangeNotifier {
  static const _prefKey = 'currency_code';
  static const supported = <String>['LKR', 'USD'];

  /// Display conversion only (UI). Adjust if you have real-time rates.
  static const double usdToLkrRate = 300.0;

  String _currency = 'USD';
  String get currency => _currency;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKey);
    if (saved != null && supported.contains(saved)) {
      _currency = saved;
    }
  }

  Future<void> setCurrency(String code) async {
    if (!supported.contains(code)) return;
    if (_currency == code) return;
    _currency = code;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, code);
  }

  double convertFromUsd(double usd) {
    if (_currency == 'LKR') return usd * usdToLkrRate;
    return usd;
  }

  String format(double usdAmount, {int? decimalDigits}) {
    final amount = convertFromUsd(usdAmount);
    final digits = decimalDigits ?? (_currency == 'LKR' ? 0 : 2);

    if (_currency == 'LKR') {
      final fmt = NumberFormat.currency(
        name: 'LKR',
        symbol: 'LKR ',
        decimalDigits: digits,
      );
      return fmt.format(amount);
    }

    final fmt = NumberFormat.currency(
      name: 'USD',
      symbol: '\$',
      decimalDigits: digits,
    );
    return fmt.format(amount);
  }

  String formatRangeUsd(double lowUsd, double highUsd) {
    return '${format(lowUsd)} - ${format(highUsd)}';
  }
}

