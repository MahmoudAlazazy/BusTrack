import 'package:flutter/material.dart';

import 'core/di/app_dependencies.dart';
import 'core/settings/app_settings_controller.dart';
import 'features/app/presentation/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSettingsController.instance.loadSavedSettings();
  // Bring back the stored session and check it with the server, so a passenger
  // who signed in once lands in the app and one whose session really ended
  // lands on the sign-in screen.
  await AppDependencies.authApi.restoreSession();
  runApp(const BusTrackApp());
}
