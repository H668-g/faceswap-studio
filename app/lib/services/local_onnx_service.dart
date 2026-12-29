import 'dart:io';

import 'package:dio/dio.dart';
import 'package:faceswap_studio/core/constants/app_constants.dart';
import 'package:faceswap_studio/core/errors/swap_exception.dart';
import 'package:faceswap_studio/models/app_settings.dart';
import 'package:faceswap_studio/models/media_asset.dart';
import 'package:faceswap_studio/models/swap_result.dart';
import 'package:faceswap_studio/services/swap_engine.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class OnnxModelStatus {
  const OnnxModelStatus({
    required this.spec,
    required this.exists,
    required this.filePath,
    required this.actualSizeBytes,
  });

  final OnnxModelSpec spec;
  final bool exists;
  final String filePath;
  final int actualSizeBytes;

  String get formattedActualSize {
    if (!exists) return '未安装';
    final mb = actualSizeBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}

/// Reserved on-device ONNX Runtime inference engine.
///
/// To activate full offline inference later:
/// 1. Add `onnxruntime: ^1.4.1` (and an image processing library such as `image`)
///    in `app/pubspec.yaml`.
/// 2. Download the FP16 models listed in `AppConstants.onnxModelSpecs` into
///    `<appDocumentsDir>/onnx_models/`.
/// 3. Replace the `OrtSession` execution block in [swap] with:
///    - SCRFD (`det_10g.onnx`) face detection & 5-point landmark alignment
///    - ArcFace (`w600k_r50.onnx`) 512-d embedding extraction
///    - InSwapper (`inswapper_128_fp16.onnx`) face replacement tensor inference
///    - Optional GFPGAN (`gfpgan_1.4_fp16.onnx`) 512x512 face restoration
///    - Poisson/feathered alpha blending back onto target frame
class LocalOnnxSwapService implements FaceSwapEngine {
  @override
  EngineMode get mode => EngineMode.localOnnx;

  Future<Directory> getModelsDirectory() async {
    final docDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docDir.path, AppConstants.onnxModelsFolderName));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<List<OnnxModelStatus>> inspectInstalledModels() async {
    final dir = await getModelsDirectory();
    final statuses = <OnnxModelStatus>[];
    for (final spec in AppConstants.onnxModelSpecs) {
      final file = File(p.join(dir.path, spec.fileName));
      final exists = await file.exists();
      final size = exists ? await file.length() : 0;
      statuses.add(
        OnnxModelStatus(
          spec: spec,
          exists: exists,
          filePath: file.path,
          actualSizeBytes: size,
        ),
      );
    }
    return statuses;
  }

  @override
  Future<EngineHealthReport> checkHealth() async {
    final statuses = await inspectInstalledModels();
    final requiredModels =
        statuses.where((s) => s.spec.requiredForBaseSwap).toList();
    final readyCount = requiredModels.where((s) => s.exists).length;

    if (readyCount == requiredModels.length) {
      return const EngineHealthReport(
        isHealthy: false,
        summary: '模型文件已就绪，但当前 APK 尚未集成 ONNX Runtime 原生推理插件',
        modelStatus: '需接入 onnxruntime Flutter 插件后启用',
      );
    }

    return EngineHealthReport(
      isHealthy: false,
      summary: '端侧模型未就绪（$readyCount/${requiredModels.length} 个必需模型已放置）',
      modelStatus: '请切换至云端 API 模式，或按设置页引导接入本地模型',
    );
  }

  @override
  Future<SwapResult> swap({
    required MediaAsset sourceFace,
    required MediaAsset targetMedia,
    required SwapMediaMode mediaMode,
    required bool enhanceFace,
    void Function(SwapProgress progress)? onProgress,
    CancelToken? cancelToken,
  }) async {
    onProgress?.call(
      const SwapProgress(
        stage: SwapStage.preparing,
        fraction: 0.1,
        statusText: '正在检查端侧 ONNX 模型目录...',
      ),
    );

    final statuses = await inspectInstalledModels();
    final missingRequired = statuses
        .where((s) => s.spec.requiredForBaseSwap && !s.exists)
        .map((s) => s.spec.fileName)
        .toList();

    if (missingRequired.isNotEmpty) {
      final dir = await getModelsDirectory();
      throw SwapException(
        type: SwapErrorType.localModelNotReady,
        message: '本地 ONNX 推理模型尚未下载（缺少 ${missingRequired.join('、')}）',
        suggestion:
            '当前版本为端侧推理预留接口。请前往“设置”切换至云端 API 模式使用，或将模型放入 ${dir.path}',
      );
    }

    // All model files exist on disk; notify caller that native runtime binding
    // is intentionally decoupled in the lightweight release APK to keep APK size
    // small (~25 MB instead of 600+ MB).
    throw const SwapException(
      type: SwapErrorType.localModelNotReady,
      message: '已检测到本地模型文件，但轻量化发行版尚未编译 ONNX Runtime 原生库',
      suggestion: '开发者请按 README《端侧 ONNX 本地推理扩展指南》接入 onnxruntime 插件并重新编译',
    );
  }
}
