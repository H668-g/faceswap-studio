import 'package:faceswap_studio/core/constants/app_constants.dart';
import 'package:faceswap_studio/models/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final engineKey = prefs.getString(AppConstants.prefEngineMode);
    final mediaKey = prefs.getString(AppConstants.prefMediaMode);
    final enhanceFace = prefs.getBool(AppConstants.prefEnhanceFace) ?? true;
    final apiBaseUrl =
        prefs.getString(AppConstants.prefApiBaseUrl) ??
        AppConstants.defaultApiBaseUrl;
    final accepted =
        prefs.getBool(AppConstants.prefDisclaimerAccepted) ?? false;

    return AppSettings(
      engineMode: EngineMode.fromKey(engineKey),
      mediaMode: SwapMediaMode.fromKey(mediaKey),
      enhanceFace: enhanceFace,
      apiBaseUrl: apiBaseUrl,
      hasAcceptedDisclaimer: accepted,
    );
  }

  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.setString(
        AppConstants.prefEngineMode,
        settings.engineMode.storageKey,
      ),
      prefs.setString(
        AppConstants.prefMediaMode,
        settings.mediaMode.apiValue,
      ),
      prefs.setBool(AppConstants.prefEnhanceFace, settings.enhanceFace),
      prefs.setString(
        AppConstants.prefApiBaseUrl,
        settings.normalizedApiBaseUrl,
      ),
      prefs.setBool(
        AppConstants.prefDisclaimerAccepted,
        settings.hasAcceptedDisclaimer,
      ),
    ]);
  }
}
