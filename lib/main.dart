import 'package:flutter/material.dart';

import 'app.dart';
import 'state/app_settings_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await AppSettings.load();
  runApp(DraftlyApp(initialSettings: settings));
}
