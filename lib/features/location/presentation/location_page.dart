import 'package:flutter/material.dart';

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
              const Text(
                'امنح إذن الموقع',
                style: TextStyle(fontSize: 29, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              const Text(
                'لإظهار موقعك على الخريطة\nومعرفة أقرب الأتوبيسات',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  height: 1.6,
                  color: Colors.black54,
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
                  child: const Text(
                    'السماح الآن',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              TextButton(
                onPressed: () => _go(context),
                child: const Text(
                  'لاحقاً',
                  style: TextStyle(fontSize: 17, color: Colors.black54),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
