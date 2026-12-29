import 'package:faceswap_studio/core/constants/app_constants.dart';

enum EngineMode {
  cloudApi('cloud_api', '云端 API 模式', '通过 FastAPI 后端推理（默认可用）'),
  localOnnx('local_onnx', '本地 ONNX（预留）', '端侧离线推理接口与模型引导');

  const EngineMode(this.storageKey, this.label, this.subtitle);

  final String storageKey;
  final String label;
  final String subtitle;

  static EngineMode fromKey(String? value) {
    return EngineMode.values.firstWhere(
      (mode) => mode.storageKey == value,
      orElse: () => EngineMode.cloudApi,
    );
  }
}

enum SwapMediaMode {
  image('image', '图片换脸'),
  video('video', '视频换脸');

  const SwapMediaMode(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static SwapMediaMode fromKey(String? value) {
    return SwapMediaMode.values.firstWhere(
      (mode) => mode.apiValue == value,
      orElse: () => SwapMediaMode.image,
    );
  }
}

class AppSettings {
  const AppSettings({
    this.engineMode = EngineMode.cloudApi,
    this.mediaMode = SwapMediaMode.image,
    this.enhanceFace = true,
    this.apiBaseUrl = AppConstants.defaultApiBaseUrl,
    this.hasAcceptedDisclaimer = false,
  });

  final EngineMode engineMode;
  final SwapMediaMode mediaMode;
  final bool enhanceFace;
  final String apiBaseUrl;
  final bool hasAcceptedDisclaimer;

  String get normalizedApiBaseUrl {
    final trimmed = apiBaseUrl.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  static bool isValidApiUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return false;
    return (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty;
  }

  AppSettings copyWith({
    EngineMode? engineMode,
    SwapMediaMode? mediaMode,
    bool? enhanceFace,
    String? apiBaseUrl,
    bool? hasAcceptedDisclaimer,
  }) {
    return AppSettings(
      engineMode: engineMode ?? this.engineMode,
      mediaMode: mediaMode ?? this.mediaMode,
      enhanceFace: enhanceFace ?? this.enhanceFace,
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
      hasAcceptedDisclaimer:
          hasAcceptedDisclaimer ?? this.hasAcceptedDisclaimer,
    );
  }
}
