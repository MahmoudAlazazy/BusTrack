import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations.dart';
import '../../home/presentation/home_page.dart';

class LocationPage extends StatelessWidget {
  const LocationPage({super.key});
  void _go(BuildContext context) => Navigator.pushReplacement(
    context,
    MaterialPageRoute(builder: (_) => const HomePage()),
  );
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          child: Column(
            children: [
              const Spacer(),
              SizedBox(
                width: 240,
                height: 240,
                child: Image.asset('assets/location_permission.png'),
              ),
              const SizedBox(height: 34),
              Text(
                context.l10n.get('allowLocation'),
                style: TextStyle(fontSize: 29, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              Text(
                context.l10n.get('locationBody'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  height: 1.6,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: FilledButton(
                  onPressed: () => _go(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFF6500),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: Text(
                    context.l10n.get('allowNow'),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              TextButton(
                onPressed: () => _go(context),
                child: Text(
                  context.l10n.get('later'),
                  style: TextStyle(fontSize: 17),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
