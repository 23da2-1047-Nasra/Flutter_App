import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_ecommerce_app/services/theme_mode_service.dart';

void main() {
  testWidgets('ThemeModeService reads stored preference', (WidgetTester tester) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{'app_theme_mode': 'dark'});
    final themeModeService = ThemeModeService();
    await themeModeService.load();
    expect(themeModeService.themeMode, ThemeMode.dark);
  });
}
