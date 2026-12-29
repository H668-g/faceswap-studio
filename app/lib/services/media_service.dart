import 'dart:io';

import 'package:faceswap_studio/core/constants/app_constants.dart';
import 'package:faceswap_studio/core/errors/swap_exception.dart';
import 'package:faceswap_studio/models/media_asset.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

class MediaService {
  MediaService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<MediaAsset?> pickImage({required ImageSource source}) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 95,
      );
      if (picked == null) return null;

      final file = File(picked.path);
      final sizeBytes = await file.length();
      if (sizeBytes > AppConstants.maxImageSizeBytes) {
        throw const SwapException(
          type: SwapErrorType.fileTooLarge,
          message: '所选图片超过 25 MB 上限',
          suggestion: '请裁剪或压缩图片后再上传',
        );
      }
      return MediaAsset(
        path: picked.path,
        isVideo: false,
        fileName: p.basename(picked.path),
        sizeBytes: sizeBytes,
      );
    } on SwapException {
      rethrow;
    } on PlatformException catch (e) {
      throw _mapPlatformError(e, isCamera: source == ImageSource.camera);
    }
  }

  Future<MediaAsset?> pickVideo({required ImageSource source}) async {
    try {
      final picked = await _picker.pickVideo(
        source: source,
        maxDuration: const Duration(minutes: 2),
      );
      if (picked == null) return null;

      final file = File(picked.path);
      final sizeBytes = await file.length();
      if (sizeBytes > AppConstants.maxVideoSizeBytes) {
        throw const SwapException(
          type: SwapErrorType.fileTooLarge,
          message: '所选视频超过 150 MB 上限',
          suggestion: '请缩短视频时长或降低分辨率后重试',
        );
      }
      return MediaAsset(
        path: picked.path,
        isVideo: true,
        fileName: p.basename(picked.path),
        sizeBytes: sizeBytes,
      );
    } on SwapException {
      rethrow;
    } on PlatformException catch (e) {
      throw _mapPlatformError(e, isCamera: source == ImageSource.camera);
    }
  }

  Future<void> saveToGallery(
    String filePath, {
    required bool isVideo,
  }) async {
    try {
      final hasAccess = await Gal.hasAccess(toAlbum: true);
      if (!hasAccess) {
        final granted = await Gal.requestAccess(toAlbum: true);
        if (!granted) {
          throw const SwapException(
            type: SwapErrorType.permissionDenied,
            message: '未授予相册写入权限',
            suggestion: '请在系统设置中允许 FaceSwap Studio 访问照片和视频',
          );
        }
      }

      if (isVideo) {
        await Gal.putVideo(filePath, album: AppConstants.galleryAlbumName);
      } else {
        await Gal.putImage(filePath, album: AppConstants.galleryAlbumName);
      }
    } on SwapException {
      rethrow;
    } on GalException catch (e) {
      if (e.type == GalExceptionType.accessDenied) {
        throw const SwapException(
          type: SwapErrorType.permissionDenied,
          message: '系统拒绝了相册保存权限',
          suggestion: '请前往手机“应用管理 -> 权限”开启存储/相册权限',
        );
      }
      if (e.type == GalExceptionType.notSupportedFormat) {
        throw const SwapException(
          type: SwapErrorType.unsupportedFormat,
          message: '当前结果文件格式不被系统相册支持',
        );
      }
      throw SwapException(
        type: SwapErrorType.unknown,
        message: '保存到相册失败：${e.type.message}',
      );
    }
  }

  Future<void> shareMedia(
    String filePath, {
    required bool isVideo,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw const SwapException(
        type: SwapErrorType.unknown,
        message: '待分享的结果文件已不存在',
      );
    }
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(filePath)],
        text: isVideo
            ? '由 FaceSwap Studio 生成（仅限合法授权与娱乐学习使用）'
            : '由 FaceSwap Studio 生成（仅限合法授权与娱乐学习使用）',
      ),
    );
  }

  SwapException _mapPlatformError(
    PlatformException e, {
    required bool isCamera,
  }) {
    final code = e.code.toLowerCase();
    if (code.contains('denied') || code.contains('permission')) {
      return SwapException(
        type: SwapErrorType.permissionDenied,
        message: isCamera ? '未获得相机权限' : '未获得相册读取权限',
        suggestion: '请在系统设置中为 FaceSwap Studio 开启相应权限',
      );
    }
    return SwapException(
      type: SwapErrorType.unknown,
      message: e.message ?? (isCamera ? '调用相机失败' : '打开相册失败'),
    );
  }
}
