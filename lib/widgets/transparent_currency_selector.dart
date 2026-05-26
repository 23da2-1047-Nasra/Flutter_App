import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/currency_service.dart';
import '../theme/app_theme.dart';

/// Transparent LKR / USD picker for headers on colored backgrounds.
class TransparentCurrencySelector extends StatelessWidget {
  final Color textColor;
  final Color iconColor;
  final EdgeInsets padding;

  const TransparentCurrencySelector({
    super.key,
    this.textColor = Colors.white,
    this.iconColor = Colors.white,
    this.padding = const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<CurrencyService>(
      builder: (context, currency, _) {
        return Material(
          color: Colors.transparent,
          child: PopupMenuButton<String>(
            tooltip: 'Currency',
            position: PopupMenuPosition.under,
            offset: const Offset(0, 6),
            elevation: 8,
            shadowColor: Colors.black26,
            color: Theme.of(context).brightness == Brightness.dark
                ? AppColors.darkSurface
                : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: currency.setCurrency,
            itemBuilder: (ctx) => CurrencyService.supported
                .map(
                  (c) => PopupMenuItem<String>(
                    value: c,
                    child: Row(
                      children: [
                        Expanded(child: Text(c)),
                        if (c == currency.currency)
                          const Icon(
                            Icons.check_rounded,
                            color: AppColors.accentBlue,
                            size: 18,
                          ),
                      ],
                    ),
                  ),
                )
                .toList(),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              splashColor: textColor.withValues(alpha: 0.12),
              highlightColor: textColor.withValues(alpha: 0.06),
              child: Padding(
                padding: padding,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      currency.currency,
                      style: TextStyle(
                        color: textColor.withValues(alpha: 0.95),
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: iconColor,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
