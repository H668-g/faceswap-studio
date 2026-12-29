import 'package:dio/dio.dart';
import 'package:faceswap_studio/models/app_settings.dart';
import 'package:faceswap_studio/models/media_asset.dart';
import 'package:faceswap_studio/models/swap_result.dart';

enum SwapStage {
  preparing,
  uploading,
  processing,
  downloading,
}

class SwapProgress {
  const SwapProgress({
    required this.stage,
    required this.fraction,
    required this.statusText,
  });

  final SwapStage stage;
  final double fraction;
  final String statusText;
}

class EngineHealthReport {
  const EngineHealthReport({
    required this.isHealthy,
    required this.summary,
    this.latencyMs,
    this.serverVersion,
    this.modelStatus,
    this.isDemoMode = false,
  });

  final bool isHealthy;
  final String summary;
  final int? latencyMs;
  final String? serverVersion;
  final String? modelStatus;
  final bool isDemoMode;
}

abstract class FaceSwapEngine {
  EngineMode get mode;

  Future<EngineHealthReport> checkHealth();

  Future<SwapResult> swap({
    required MediaAsset sourceFace,
    required MediaAsset targetMedia,
    required SwapMediaMode mediaMode,
    required bool enhanceFace,
    void Function(SwapProgress progress)? onProgress,
    CancelToken? cancelToken,
  });
}
