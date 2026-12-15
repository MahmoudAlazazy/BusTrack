import 'package:flutter/material.dart';

import 'core/di/app_dependencies.dart';
import 'core/settings/app_settings_controller.dart';
import 'features/app/presentation/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSettingsController.instance.loadSavedSettings();
  // Bring back the stored session so a signed-in passenger lands in the app.
  await AppDependencies.authApi.restore();
  runApp(const BusTrackApp());
}
