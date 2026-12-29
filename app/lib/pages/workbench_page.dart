import 'package:dio/dio.dart';
import 'package:faceswap_studio/core/errors/swap_exception.dart';
import 'package:faceswap_studio/core/theme/app_theme.dart';
import 'package:faceswap_studio/models/app_settings.dart';
import 'package:faceswap_studio/models/media_asset.dart';
import 'package:faceswap_studio/pages/result_page.dart';
import 'package:faceswap_studio/services/cloud_swap_service.dart';
import 'package:faceswap_studio/services/local_onnx_service.dart';
import 'package:faceswap_studio/services/media_service.dart';
import 'package:faceswap_studio/services/swap_engine.dart';
import 'package:faceswap_studio/widgets/media_picker_card.dart';
import 'package:faceswap_studio/widgets/status_banner.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class WorkbenchPage extends StatefulWidget {
  const WorkbenchPage({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
    required this.onOpenSettingsTab,
  });

  final AppSettings settings;
  final ValueChanged<AppSettings> onSettingsChanged;
  final VoidCallback onOpenSettingsTab;

  @override
  State<WorkbenchPage> createState() => _WorkbenchPageState();
}

class _WorkbenchPageState extends State<WorkbenchPage> {
  final MediaService _mediaService = MediaService();

  MediaAsset? _sourceFace;
  MediaAsset? _targetMedia;
  bool _isRunning = false;
  SwapProgress? _progress;
  SwapException? _lastError;
  CancelToken? _cancelToken;

  bool get _isVideoMode => widget.settings.mediaMode == SwapMediaMode.video;

  Future<void> _pickSource(ImageSource source) async {
    try {
      final asset = await _mediaService.pickImage(source: source);
      if (!mounted || asset == null) return;
      setState(() {
        _sourceFace = asset;
        _lastError = null;
      });
    } on SwapException catch (e) {
      _handleException(e);
    }
  }

  Future<void> _pickTarget(ImageSource source) async {
    try {
      final asset = _isVideoMode
          ? await _mediaService.pickVideo(source: source)
          : await _mediaService.pickImage(source: source);
      if (!mounted || asset == null) return;
      setState(() {
        _targetMedia = asset;
        _lastError = null;
      });
    } on SwapException catch (e) {
      _handleException(e);
    }
  }

  void _onModeChanged(SwapMediaMode mode) {
    if (mode == widget.settings.mediaMode) return;
    final targetMismatch =
        _targetMedia != null && _targetMedia!.isVideo != (mode == SwapMediaMode.video);
    widget.onSettingsChanged(widget.settings.copyWith(mediaMode: mode));
    if (targetMismatch) {
      setState(() => _targetMedia = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('已切换至${mode.label}，已清空不匹配的目标素材'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _onEnhanceToggled(bool value) {
    widget.onSettingsChanged(widget.settings.copyWith(enhanceFace: value));
  }

  Future<void> _startSwap() async {
    final source = _sourceFace;
    final target = _targetMedia;
    if (source == null || target == null || _isRunning) return;

    final FaceSwapEngine engine =
        widget.settings.engineMode == EngineMode.cloudApi
            ? CloudSwapService(apiBaseUrl: widget.settings.normalizedApiBaseUrl)
            : LocalOnnxSwapService();

    final cancelToken = CancelToken();
    setState(() {
      _isRunning = true;
      _lastError = null;
      _cancelToken = cancelToken;
      _progress = const SwapProgress(
        stage: SwapStage.preparing,
        fraction: 0.05,
        statusText: '正在初始化换脸任务...',
      );
    });

    try {
      final result = await engine.swap(
        sourceFace: source,
        targetMedia: target,
        mediaMode: widget.settings.mediaMode,
        enhanceFace: widget.settings.enhanceFace,
        cancelToken: cancelToken,
        onProgress: (p) {
          if (!mounted) return;
          setState(() => _progress = p);
        },
      );

      if (!mounted) return;
      setState(() {
        _isRunning = false;
        _progress = null;
        _cancelToken = null;
      });

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ResultPage(result: result),
        ),
      );
    } on SwapException catch (e) {
      if (!mounted) return;
      setState(() {
        _isRunning = false;
        _progress = null;
        _cancelToken = null;
      });
      if (e.type == SwapErrorType.cancelled) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已取消换脸任务')),
        );
        return;
      }
      _handleException(e);
    }
  }

  void _cancelTask() {
    _cancelToken?.cancel('user_cancelled');
  }

  void _handleException(SwapException e) {
    setState(() => _lastError = e);
    if (!mounted) return;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(
              e.type == SwapErrorType.localModelNotReady
                  ? Icons.memory_rounded
                  : Icons.error_outline_rounded,
              color: e.type == SwapErrorType.localModelNotReady
                  ? AppColors.warning
                  : AppColors.error,
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                '无法完成换脸任务',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              e.message,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14,
                height: 1.45,
              ),
            ),
            if (e.suggestion != null && e.suggestion!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  '建议：${e.suggestion}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (e.shouldOpenSettings)
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                widget.onOpenSettingsTab();
              },
              child: const Text('前往设置'),
            ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canStart = _sourceFace != null && _targetMedia != null && !_isRunning;
    final isCloud = widget.settings.engineMode == EngineMode.cloudApi;

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildHeader(isCloud),
                const SizedBox(height: 16),
                _buildOptionsCard(),
                const SizedBox(height: 14),
                if (!isCloud) ...[
                  StatusBanner(
                    tone: BannerTone.warning,
                    title: '当前为本地 ONNX 推理模式（预留）',
                    subtitle: '轻量化 APK 未内置模型权重；若需立即体验，可切换回云端 FastAPI 模式。',
                    actionLabel: '去设置',
                    onAction: widget.onOpenSettingsTab,
                  ),
                  const SizedBox(height: 14),
                ],
                if (_lastError != null && !_isRunning) ...[
                  StatusBanner(
                    tone: _lastError!.type == SwapErrorType.localModelNotReady
                        ? BannerTone.warning
                        : BannerTone.error,
                    title: _lastError!.message,
                    subtitle: _lastError!.suggestion,
                    actionLabel: _lastError!.shouldOpenSettings ? '设置' : null,
                    onAction: _lastError!.shouldOpenSettings
                        ? widget.onOpenSettingsTab
                        : null,
                  ),
                  const SizedBox(height: 14),
                ],
                MediaPickerCard(
                  stepLabel: 'STEP 01',
                  title: '源人脸（Source）',
                  subtitle: '选择清晰的正面单人照片作为换脸来源',
                  asset: _sourceFace,
                  isVideoMode: false,
                  accentColor: AppColors.primary,
                  enabled: !_isRunning,
                  onPickGallery: () => _pickSource(ImageSource.gallery),
                  onPickCamera: () => _pickSource(ImageSource.camera),
                  onClear: () => setState(() => _sourceFace = null),
                ),
                const SizedBox(height: 14),
                MediaPickerCard(
                  stepLabel: 'STEP 02',
                  title: _isVideoMode ? '目标视频（Target）' : '目标图片（Target）',
                  subtitle: _isVideoMode
                      ? '选择需要替换人脸的短视频素材'
                      : '选择需要替换人脸的目标照片',
                  asset: _targetMedia,
                  isVideoMode: _isVideoMode,
                  accentColor: AppColors.secondary,
                  enabled: !_isRunning,
                  onPickGallery: () => _pickTarget(ImageSource.gallery),
                  onPickCamera: () => _pickTarget(ImageSource.camera),
                  onClear: () => setState(() => _targetMedia = null),
                ),
                const SizedBox(height: 18),
                if (_isRunning && _progress != null)
                  _buildProgressCard(_progress!)
                else
                  _buildStartButton(canStart),
                const SizedBox(height: 12),
                const Center(
                  child: Text(
                    '仅限娱乐、学习与合法授权素材使用',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isCloud) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [AppColors.primary, Color(0xFF9E7BFF)],
                ).createShader(bounds),
                child: const Text(
                  'FaceSwap Studio',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                '开源 AI 人脸融合工作台',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: widget.onOpenSettingsTab,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: (isCloud ? AppColors.primary : AppColors.warning)
                  .withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: (isCloud ? AppColors.primary : AppColors.warning)
                    .withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCloud ? AppColors.primary : AppColors.warning,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  isCloud ? '云端 FastAPI' : '本地 ONNX',
                  style: TextStyle(
                    color: isCloud ? AppColors.primary : AppColors.warning,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOptionsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                const Text(
                  '换脸模式',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                SegmentedButton<SwapMediaMode>(
                  showSelectedIcon: false,
                  style: ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    backgroundColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return AppColors.primary.withValues(alpha: 0.2);
                      }
                      return AppColors.background;
                    }),
                    foregroundColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return AppColors.primary;
                      }
                      return AppColors.textSecondary;
                    }),
                    side: const WidgetStatePropertyAll(
                      BorderSide(color: AppColors.border),
                    ),
                  ),
                  segments: const [
                    ButtonSegment(
                      value: SwapMediaMode.image,
                      icon: Icon(Icons.image_outlined, size: 16),
                      label: Text('图片'),
                    ),
                    ButtonSegment(
                      value: SwapMediaMode.video,
                      icon: Icon(Icons.videocam_outlined, size: 16),
                      label: Text('视频'),
                    ),
                  ],
                  selected: {widget.settings.mediaMode},
                  onSelectionChanged: _isRunning
                      ? null
                      : (selection) => _onModeChanged(selection.first),
                ),
              ],
            ),
            const Divider(height: 22),
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.auto_fix_high_rounded,
                    color: AppColors.secondary,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '面部高清修复',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '开启 GFPGAN 细节增强（耗时略增）',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: widget.settings.enhanceFace,
                  onChanged: _isRunning ? null : _onEnhanceToggled,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStartButton(bool enabled) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: enabled
            ? const LinearGradient(
                colors: [AppColors.primary, AppColors.secondary],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              )
            : null,
        color: enabled ? null : AppColors.surfaceElevated,
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.30),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: enabled ? _startSwap : null,
          child: SizedBox(
            height: 54,
            width: double.infinity,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  color: enabled ? const Color(0xFF041019) : AppColors.textMuted,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  enabled ? '开始 AI 换脸' : '请先上传源人脸与目标素材',
                  style: TextStyle(
                    color: enabled ? const Color(0xFF041019) : AppColors.textMuted,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressCard(SwapProgress progress) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    progress.statusText,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '${(progress.fraction * 100).round()}%',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress.fraction,
                minHeight: 7,
                backgroundColor: AppColors.background,
                valueColor: const AlwaysStoppedAnimation(AppColors.primary),
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _cancelTask,
                icon: const Icon(Icons.stop_circle_outlined, size: 17),
                label: const Text('取消任务'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.error,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
