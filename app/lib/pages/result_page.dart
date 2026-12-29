import 'dart:io';

import 'package:faceswap_studio/core/constants/app_constants.dart';
import 'package:faceswap_studio/core/errors/swap_exception.dart';
import 'package:faceswap_studio/core/theme/app_theme.dart';
import 'package:faceswap_studio/models/swap_result.dart';
import 'package:faceswap_studio/services/media_service.dart';
import 'package:faceswap_studio/widgets/before_after_slider.dart';
import 'package:faceswap_studio/widgets/status_banner.dart';
import 'package:faceswap_studio/widgets/video_preview_box.dart';
import 'package:flutter/material.dart';

enum _PreviewMode { compare, afterOnly, beforeOnly }

class ResultPage extends StatefulWidget {
  const ResultPage({
    super.key,
    required this.result,
  });

  final SwapResult result;

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  final MediaService _mediaService = MediaService();

  _PreviewMode _previewMode = _PreviewMode.compare;
  bool _showOriginalVideo = false;
  bool _isSaving = false;
  bool _isSaved = false;

  Future<void> _saveToGallery() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await _mediaService.saveToGallery(
        widget.result.outputPath,
        isVideo: widget.result.isVideo,
      );
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _isSaved = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('已保存至手机相册「${AppConstants.galleryAlbumName}」'),
        ),
      );
    } on SwapException catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.error.withValues(alpha: 0.9),
        ),
      );
    }
  }

  Future<void> _share() async {
    try {
      await _mediaService.shareMedia(
        widget.result.outputPath,
        isVideo: widget.result.isVideo,
      );
    } on SwapException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;

    return Scaffold(
      appBar: AppBar(
        title: const Text('换脸结果'),
        actions: [
          IconButton(
            tooltip: '分享结果',
            onPressed: _share,
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
          child: Column(
            children: [
              if (result.isDemoOutput) ...[
                const StatusBanner(
                  tone: BannerTone.warning,
                  title: '当前为联调 Demo 输出',
                  subtitle: '后端处于演示模式，未加载 InsightFace 真实权重；接入模型后即可输出真实换脸画面。',
                ),
                const SizedBox(height: 12),
              ],
              _buildViewToggle(result.isVideo),
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: result.isVideo
                      ? VideoPreviewBox(
                          videoPath: _showOriginalVideo
                              ? result.targetPath
                              : result.outputPath,
                        )
                      : _buildImagePreview(result),
                ),
              ),
              const SizedBox(height: 12),
              _buildMetaCard(result),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: FilledButton.icon(
                      onPressed: _isSaving ? null : _saveToGallery,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF002029),
                              ),
                            )
                          : Icon(
                              _isSaved
                                  ? Icons.check_circle_rounded
                                  : Icons.download_rounded,
                            ),
                      label: Text(_isSaved ? '已保存到相册' : '保存到相册'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: OutlinedButton.icon(
                      onPressed: _share,
                      icon: const Icon(Icons.share_rounded, size: 18),
                      label: const Text('分享'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildViewToggle(bool isVideo) {
    if (isVideo) {
      return SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: false, label: Text('换脸结果')),
          ButtonSegment(value: true, label: Text('原始视频')),
        ],
        selected: {_showOriginalVideo},
        onSelectionChanged: (s) => setState(() => _showOriginalVideo = s.first),
      );
    }

    return SegmentedButton<_PreviewMode>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(value: _PreviewMode.compare, label: Text('滑动对比')),
        ButtonSegment(value: _PreviewMode.afterOnly, label: Text('仅看结果')),
        ButtonSegment(value: _PreviewMode.beforeOnly, label: Text('仅看原图')),
      ],
      selected: {_previewMode},
      onSelectionChanged: (s) => setState(() => _previewMode = s.first),
    );
  }

  Widget _buildImagePreview(SwapResult result) {
    if (_previewMode == _PreviewMode.compare) {
      return BeforeAfterSlider(
        beforeImagePath: result.targetPath,
        afterImagePath: result.outputPath,
      );
    }
    final path = _previewMode == _PreviewMode.afterOnly
        ? result.outputPath
        : result.targetPath;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: InteractiveViewer(
        minScale: 1,
        maxScale: 4,
        child: Image.file(
          File(path),
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => const Center(
            child: Text('图片加载失败'),
          ),
        ),
      ),
    );
  }

  Widget _buildMetaCard(SwapResult result) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _MetaItem(label: '耗时', value: result.formattedElapsed),
            _MetaItem(label: '大小', value: result.formattedSize),
            _MetaItem(
              label: '高清修复',
              value: result.enhanceFace ? '已开启' : '未开启',
              highlight: result.enhanceFace,
            ),
            _MetaItem(
              label: '引擎',
              value: result.engineMode.storageKey == 'cloud_api' ? '云端 API' : 'ONNX',
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            color: highlight ? AppColors.primary : AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
