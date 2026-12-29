import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:faceswap_studio/core/errors/swap_exception.dart';
import 'package:faceswap_studio/models/app_settings.dart';
import 'package:faceswap_studio/models/media_asset.dart';
import 'package:faceswap_studio/models/swap_result.dart';
import 'package:faceswap_studio/services/swap_engine.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class CloudSwapService implements FaceSwapEngine {
  CloudSwapService({
    required String apiBaseUrl,
    Dio? dio,
  }) : _baseUrl = _normalizeBaseUrl(apiBaseUrl),
       _dio = dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 15),
               sendTimeout: const Duration(minutes: 2),
               receiveTimeout: const Duration(minutes: 5),
             ),
           );

  final String _baseUrl;
  final Dio _dio;

  static String _normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  @override
  EngineMode get mode => EngineMode.cloudApi;

  void _ensureValidUrl() {
    if (!AppSettings.isValidApiUrl(_baseUrl)) {
      throw const SwapException(
        type: SwapErrorType.invalidServerUrl,
        message: '后端 API 地址格式无效',
        suggestion: '请输入以 http:// 或 https:// 开头的完整地址，例如 http://192.168.1.100:8000',
      );
    }
  }

  @override
  Future<EngineHealthReport> checkHealth() async {
    _ensureValidUrl();
    final stopwatch = Stopwatch()..start();
    try {
      final response = await _dio.get<dynamic>(
        '$_baseUrl/health',
        options: Options(
          receiveTimeout: const Duration(seconds: 8),
          sendTimeout: const Duration(seconds: 8),
          responseType: ResponseType.plain,
        ),
      );
      stopwatch.stop();

      if (response.statusCode == 200) {
        String? version;
        String? modelStatus;
        bool isDemoMode = false;
        final body = response.data?.toString() ?? '';
        if (body.isNotEmpty) {
          try {
            final decoded = jsonDecode(body);
            if (decoded is Map<String, dynamic>) {
              version = decoded['version']?.toString();
              modelStatus = decoded['engine']?.toString() ??
                  decoded['model']?.toString();
              isDemoMode = decoded['demo_mode'] == true;
            }
          } catch (_) {
            // Plain text OK response is also acceptable.
          }
        }
        return EngineHealthReport(
          isHealthy: true,
          summary: isDemoMode ? '连接成功（当前后端处于联调 Demo 模式）' : '连接成功，后端服务运行正常',
          latencyMs: stopwatch.elapsedMilliseconds,
          serverVersion: version,
          modelStatus: modelStatus,
          isDemoMode: isDemoMode,
        );
      }

      return EngineHealthReport(
        isHealthy: false,
        summary: '服务返回异常状态码：HTTP ${response.statusCode}',
        latencyMs: stopwatch.elapsedMilliseconds,
      );
    } on DioException catch (e) {
      stopwatch.stop();
      final mapped = _mapDioError(e);
      return EngineHealthReport(
        isHealthy: false,
        summary: mapped.message,
        latencyMs: stopwatch.elapsedMilliseconds,
      );
    }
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
    _ensureValidUrl();
    final stopwatch = Stopwatch()..start();

    onProgress?.call(
      const SwapProgress(
        stage: SwapStage.preparing,
        fraction: 0.05,
        statusText: '正在校验本地素材文件...',
      ),
    );

    final sourceFile = File(sourceFace.path);
    final targetFile = File(targetMedia.path);
    if (!await sourceFile.exists()) {
      throw const SwapException(
        type: SwapErrorType.unknown,
        message: '源人脸图片文件不存在或已被移除',
        suggestion: '请重新选择源人脸照片',
      );
    }
    if (!await targetFile.exists()) {
      throw const SwapException(
        type: SwapErrorType.unknown,
        message: '目标素材文件不存在或已被移除',
        suggestion: '请重新选择目标图片或视频',
      );
    }

    try {
      final formData = FormData.fromMap({
        'source_image': await MultipartFile.fromFile(
          sourceFace.path,
          filename: p.basename(sourceFace.path),
        ),
        'target_media': await MultipartFile.fromFile(
          targetMedia.path,
          filename: p.basename(targetMedia.path),
        ),
        'mode': mediaMode.apiValue,
        'enhance_face': enhanceFace.toString(),
      });

      final response = await _dio.post<List<int>>(
        '$_baseUrl/api/v1/swap',
        data: formData,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.bytes,
          validateStatus: (status) => status != null && status < 600,
        ),
        onSendProgress: (sent, total) {
          if (total <= 0) return;
          final ratio = (sent / total).clamp(0.0, 1.0);
          if (ratio < 1.0) {
            onProgress?.call(
              SwapProgress(
                stage: SwapStage.uploading,
                fraction: 0.08 + ratio * 0.42,
                statusText: '正在上传素材 ${(ratio * 100).round()}%',
              ),
            );
          } else {
            onProgress?.call(
              SwapProgress(
                stage: SwapStage.processing,
                fraction: 0.58,
                statusText: mediaMode == SwapMediaMode.video
                    ? '云端正在逐帧推理合成视频，请稍候...'
                    : '云端正在执行人脸检测与融合...',
              ),
            );
          }
        },
        onReceiveProgress: (received, total) {
          if (total <= 0) {
            onProgress?.call(
              const SwapProgress(
                stage: SwapStage.downloading,
                fraction: 0.85,
                statusText: '正在接收推理结果...',
              ),
            );
            return;
          }
          final ratio = (received / total).clamp(0.0, 1.0);
          onProgress?.call(
            SwapProgress(
              stage: SwapStage.downloading,
              fraction: 0.72 + ratio * 0.26,
              statusText: '正在下载结果 ${(ratio * 100).round()}%',
            ),
          );
        },
      );

      final statusCode = response.statusCode ?? 0;
      final contentType =
          (response.headers.value(Headers.contentTypeHeader) ?? '')
              .toLowerCase();
      final bytes = response.data ?? const <int>[];
      final isDemoOutput =
          response.headers.value('x-faceswap-demo')?.toLowerCase() == 'true';

      if (statusCode < 200 || statusCode >= 300) {
        throw _mapErrorResponse(statusCode, bytes);
      }

      if (bytes.isEmpty) {
        throw const SwapException(
          type: SwapErrorType.serverError,
          message: '后端返回了空数据',
          suggestion: '请检查 FastAPI 后端日志并确认推理流水线正常输出',
        );
      }

      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      late final File outputFile;
      var demoFlag = isDemoOutput;

      if (contentType.contains('application/json')) {
        final jsonText = utf8.decode(bytes, allowMalformed: true);
        final decoded = jsonDecode(jsonText);
        if (decoded is! Map<String, dynamic>) {
          throw const SwapException(
            type: SwapErrorType.serverError,
            message: '后端返回的 JSON 格式不正确',
          );
        }
        demoFlag = demoFlag || decoded['demo_mode'] == true;

        if (decoded['result_url'] is String &&
            (decoded['result_url'] as String).isNotEmpty) {
          final rawUrl = decoded['result_url'] as String;
          final resolvedUrl = rawUrl.startsWith('http')
              ? rawUrl
              : '$_baseUrl${rawUrl.startsWith('/') ? '' : '/'}$rawUrl';
          final ext = _resolveExtension(
            pathHint: rawUrl,
            isVideo: mediaMode == SwapMediaMode.video,
          );
          outputFile = File(p.join(tempDir.path, 'faceswap_$timestamp$ext'));
          await _dio.download(
            resolvedUrl,
            outputFile.path,
            cancelToken: cancelToken,
          );
        } else if (decoded['result_base64'] is String &&
            (decoded['result_base64'] as String).isNotEmpty) {
          final rawBase64 = decoded['result_base64'] as String;
          final commaIdx = rawBase64.indexOf(',');
          final cleanBase64 =
              commaIdx >= 0 ? rawBase64.substring(commaIdx + 1) : rawBase64;
          final decodedBytes = base64Decode(cleanBase64);
          final ext = mediaMode == SwapMediaMode.video ? '.mp4' : '.png';
          outputFile = File(p.join(tempDir.path, 'faceswap_$timestamp$ext'));
          await outputFile.writeAsBytes(decodedBytes, flush: true);
        } else {
          throw const SwapException(
            type: SwapErrorType.serverError,
            message: '后端 JSON 中缺少 result_url 或 result_base64 字段',
          );
        }
      } else {
        final ext = _resolveExtension(
          contentType: contentType,
          isVideo: mediaMode == SwapMediaMode.video,
        );
        outputFile = File(p.join(tempDir.path, 'faceswap_$timestamp$ext'));
        await outputFile.writeAsBytes(bytes, flush: true);
      }

      stopwatch.stop();
      final sizeBytes = await outputFile.length();
      onProgress?.call(
        const SwapProgress(
          stage: SwapStage.downloading,
          fraction: 1.0,
          statusText: '处理完成',
        ),
      );

      return SwapResult(
        sourcePath: sourceFace.path,
        targetPath: targetMedia.path,
        outputPath: outputFile.path,
        isVideo: mediaMode == SwapMediaMode.video,
        enhanceFace: enhanceFace,
        engineMode: EngineMode.cloudApi,
        elapsed: stopwatch.elapsed,
        fileSizeBytes: sizeBytes,
        createdAt: DateTime.now(),
        isDemoOutput: demoFlag,
      );
    } on SwapException {
      rethrow;
    } on DioException catch (e) {
      throw _mapDioError(e);
    } catch (e) {
      throw SwapException(
        type: SwapErrorType.unknown,
        message: '处理过程中发生未预期错误：$e',
        suggestion: '请稍后重试或检查后端服务状态',
      );
    }
  }

  String _resolveExtension({
    String contentType = '',
    String pathHint = '',
    required bool isVideo,
  }) {
    if (contentType.contains('png')) return '.png';
    if (contentType.contains('jpeg') || contentType.contains('jpg')) {
      return '.jpg';
    }
    if (contentType.contains('webp')) return '.webp';
    if (contentType.contains('mp4')) return '.mp4';
    if (contentType.contains('quicktime')) return '.mov';

    final hintExt = p.extension(Uri.tryParse(pathHint)?.path ?? '').toLowerCase();
    if (const {'.png', '.jpg', '.jpeg', '.webp', '.mp4', '.mov'}
        .contains(hintExt)) {
      return hintExt;
    }
    return isVideo ? '.mp4' : '.png';
  }

  SwapException _mapErrorResponse(int statusCode, List<int> bytes) {
    final text = utf8.decode(bytes, allowMalformed: true);
    String errorCode = '';
    String detail = '';
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) {
        errorCode = (decoded['error_code'] ?? decoded['code'] ?? '')
            .toString()
            .toUpperCase();
        detail = (decoded['detail'] ?? decoded['message'] ?? '').toString();
      }
    } catch (_) {
      detail = text.trim();
    }

    final combined = '$errorCode ${detail.toLowerCase()}';
    if (errorCode == 'NO_FACE_DETECTED_SOURCE' ||
        (combined.contains('source') && combined.contains('no face'))) {
      return SwapException(
        type: SwapErrorType.noFaceInSource,
        statusCode: statusCode,
        message: '源人脸照片中未检测到清晰人脸',
        suggestion: '请更换光线充足、正面无遮挡的单人清晰照片',
      );
    }
    if (errorCode == 'NO_FACE_DETECTED_TARGET' ||
        (combined.contains('target') && combined.contains('no face'))) {
      return SwapException(
        type: SwapErrorType.noFaceInTarget,
        statusCode: statusCode,
        message: '目标图/视频中未检测到人脸',
        suggestion: '请确保目标画面中人脸占比清晰且未过度侧脸',
      );
    }
    if (combined.contains('no face') || combined.contains('未检测到人脸')) {
      return SwapException(
        type: SwapErrorType.noFaceInTarget,
        statusCode: statusCode,
        message: detail.isNotEmpty ? detail : '未检测到人脸',
        suggestion: '请更换正面清晰、光线充足的素材重试',
      );
    }
    if (errorCode == 'UNSUPPORTED_FORMAT' || statusCode == 415) {
      return SwapException(
        type: SwapErrorType.unsupportedFormat,
        statusCode: statusCode,
        message: detail.isNotEmpty ? detail : '不支持的文件格式',
        suggestion: '图片支持 JPG/PNG/WebP，视频支持 MP4/MOV',
      );
    }
    if (statusCode == 413) {
      return SwapException(
        type: SwapErrorType.fileTooLarge,
        statusCode: statusCode,
        message: '上传的素材文件过大',
        suggestion: '请压缩图片分辨率或裁剪视频长度后重试',
      );
    }
    if (statusCode == 404) {
      return SwapException(
        type: SwapErrorType.serverError,
        statusCode: statusCode,
        message: '未找到推理接口 /api/v1/swap（HTTP 404）',
        suggestion: '请确认后端服务地址不包含多余路径，且已正确部署 FastAPI 服务',
      );
    }

    return SwapException(
      type: SwapErrorType.serverError,
      statusCode: statusCode,
      message: detail.isNotEmpty ? detail : '后端服务处理失败（HTTP $statusCode）',
      suggestion: '请查看服务端日志或稍后重试',
    );
  }

  SwapException _mapDioError(DioException error) {
    if (error.type == DioExceptionType.cancel) {
      return const SwapException(
        type: SwapErrorType.cancelled,
        message: '已取消本次换脸任务',
      );
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return const SwapException(
        type: SwapErrorType.timeout,
        message: '请求超时，后端响应时间过长',
        suggestion: '视频推理耗时较长，请确认网络稳定或检查服务端负载',
      );
    }
    if (error.type == DioExceptionType.connectionError ||
        error.error is SocketException) {
      return SwapException(
        type: SwapErrorType.noNetwork,
        message: '无法连接到后端服务器（$_baseUrl）',
        suggestion: '请检查手机网络、后端服务是否启动，以及局域网 IP / 防火墙设置',
      );
    }
    if (error.response != null) {
      final data = error.response?.data;
      if (data is List<int>) {
        return _mapErrorResponse(error.response?.statusCode ?? 500, data);
      }
      return SwapException(
        type: SwapErrorType.serverError,
        statusCode: error.response?.statusCode,
        message: '服务端异常（HTTP ${error.response?.statusCode}）',
        suggestion: '请检查 FastAPI 后端日志',
      );
    }
    return SwapException(
      type: SwapErrorType.unknown,
      message: error.message ?? '网络请求失败',
      suggestion: '请检查网络状态与后端地址配置',
    );
  }
}
