import 'package:faceswap_studio/core/constants/app_constants.dart';
import 'package:faceswap_studio/core/theme/app_theme.dart';
import 'package:faceswap_studio/models/app_settings.dart';
import 'package:faceswap_studio/pages/home_shell.dart';
import 'package:faceswap_studio/services/settings_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.surface,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final settingsService = SettingsService();
  final initialSettings = await settingsService.load();

  runApp(
    FaceSwapApp(
      initialSettings: initialSettings,
      settingsService: settingsService,
    ),
  );
}

class FaceSwapApp extends StatelessWidget {
  const FaceSwapApp({
    super.key,
    required this.initialSettings,
    required this.settingsService,
  });

  final AppSettings initialSettings;
  final SettingsService settingsService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: AppTheme.buildDarkTheme(),
      home: HomeShell(
        initialSettings: initialSettings,
        settingsService: settingsService,
      ),
    );
  }
}
