// RadioListTile's legacy API is retained for compatibility with the current
// Flutter stable channel; migrate when the app's minimum SDK is raised.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/settings/app_settings_controller.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final controller = AppSettingsController.instance;
    return AnimatedBuilder(
      animation: controller,
      builder: (_, _) => Scaffold(
        appBar: AppBar(title: Text(context.l10n.get('settings'))),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              context.l10n.get('appearance'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Card(
              child: SwitchListTile.adaptive(
                value: controller.themeMode == ThemeMode.dark,
                onChanged: (_) => controller.toggleTheme(),
                secondary: Icon(
                  controller.themeMode == ThemeMode.dark
                      ? Icons.dark_mode_outlined
                      : Icons.light_mode_outlined,
                ),
                title: Text(
                  controller.themeMode == ThemeMode.dark
                      ? context.l10n.get('darkMode')
                      : context.l10n.get('lightMode'),
                ),
                subtitle: Text(context.l10n.get('appearance')),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              context.l10n.get('language'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Card(
              child: RadioListTile<String>(
                value: 'ar',
                groupValue: controller.locale.languageCode,
                onChanged: (_) => controller.setLocale(const Locale('ar')),
                title: Text(context.l10n.get('arabic')),
              ),
            ),
            Card(
              child: RadioListTile<String>(
                value: 'en',
                groupValue: controller.locale.languageCode,
                onChanged: (_) => controller.setLocale(const Locale('en')),
                title: Text(context.l10n.get('english')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
