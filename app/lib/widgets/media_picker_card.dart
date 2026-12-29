import 'dart:io';

import 'package:faceswap_studio/core/theme/app_theme.dart';
import 'package:faceswap_studio/models/media_asset.dart';
import 'package:flutter/material.dart';

class MediaPickerCard extends StatelessWidget {
  const MediaPickerCard({
    super.key,
    required this.stepLabel,
    required this.title,
    required this.subtitle,
    required this.asset,
    required this.isVideoMode,
    required this.accentColor,
    required this.onPickGallery,
    required this.onPickCamera,
    required this.onClear,
    this.enabled = true,
  });

  final String stepLabel;
  final String title;
  final String subtitle;
  final MediaAsset? asset;
  final bool isVideoMode;
  final Color accentColor;
  final VoidCallback onPickGallery;
  final VoidCallback onPickCamera;
  final VoidCallback onClear;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final hasAsset = asset != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    stepLabel,
                    style: TextStyle(
                      color: accentColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (hasAsset)
                  IconButton(
                    tooltip: '清除素材',
                    onPressed: enabled ? onClear : null,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (hasAsset)
              _buildPreview(asset!)
            else
              _buildEmptyDropzone(),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: enabled ? onPickGallery : null,
                    icon: Icon(
                      isVideoMode
                          ? Icons.video_library_outlined
                          : Icons.photo_library_outlined,
                      size: 18,
                    ),
                    label: Text(isVideoMode ? '相册选视频' : '相册选择'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: enabled ? onPickCamera : null,
                    icon: Icon(
                      isVideoMode
                          ? Icons.videocam_outlined
                          : Icons.photo_camera_outlined,
                      size: 18,
                    ),
                    label: Text(isVideoMode ? '录制视频' : '拍照上传'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyDropzone() {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: enabled ? onPickGallery : null,
      child: Container(
        height: 132,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.border,
            width: 1.2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isVideoMode
                    ? Icons.movie_creation_outlined
                    : Icons.face_retouching_natural_outlined,
                color: accentColor,
                size: 24,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              isVideoMode ? '支持 MP4 / MOV（≤150MB）' : '支持 JPG / PNG / WebP（≤25MB）',
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreview(MediaAsset media) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.45)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (media.isVideo)
            Container(
              height: 132,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    accentColor.withValues(alpha: 0.16),
                    AppColors.surfaceElevated,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.play_circle_fill_rounded,
                    size: 48,
                    color: accentColor,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '已选择视频素材',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          else
            SizedBox(
              height: 168,
              width: double.infinity,
              child: Image.file(
                File(media.path),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: AppColors.textMuted,
                    size: 36,
                  ),
                ),
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: AppColors.surfaceElevated,
            child: Row(
              children: [
                Icon(
                  media.isVideo ? Icons.videocam : Icons.image,
                  size: 15,
                  color: accentColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    media.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  media.formattedSize,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
