import 'package:flutter/material.dart';

import 'core/settings/app_settings_controller.dart';
import 'features/app/presentation/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSettingsController.instance.loadSavedSettings();
  runApp(const BusTrackApp());
}
