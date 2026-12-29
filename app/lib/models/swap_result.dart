import 'package:faceswap_studio/models/app_settings.dart';

class SwapResult {
  const SwapResult({
    required this.sourcePath,
    required this.targetPath,
    required this.outputPath,
    required this.isVideo,
    required this.enhanceFace,
    required this.engineMode,
    required this.elapsed,
    required this.fileSizeBytes,
    required this.createdAt,
    this.isDemoOutput = false,
  });

  final String sourcePath;
  final String targetPath;
  final String outputPath;
  final bool isVideo;
  final bool enhanceFace;
  final EngineMode engineMode;
  final Duration elapsed;
  final int fileSizeBytes;
  final DateTime createdAt;
  final bool isDemoOutput;

  String get formattedSize {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  String get formattedElapsed {
    final seconds = elapsed.inMilliseconds / 1000.0;
    return '${seconds.toStringAsFixed(seconds >= 10 ? 1 : 2)}s';
  }
}
