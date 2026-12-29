import 'package:faceswap_studio/core/constants/app_constants.dart';
import 'package:faceswap_studio/core/theme/app_theme.dart';
import 'package:faceswap_studio/models/app_settings.dart';
import 'package:faceswap_studio/services/cloud_swap_service.dart';
import 'package:faceswap_studio/services/local_onnx_service.dart';
import 'package:faceswap_studio/services/swap_engine.dart';
import 'package:faceswap_studio/widgets/status_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
  });

  final AppSettings settings;
  final ValueChanged<AppSettings> onSettingsChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final LocalOnnxSwapService _onnxService = LocalOnnxSwapService();
  late final TextEditingController _urlController;

  String? _urlError;
  bool _isTesting = false;
  EngineHealthReport? _healthReport;

  String _modelsDirPath = '';
  List<OnnxModelStatus> _modelStatuses = const [];
  bool _isLoadingModels = true;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.settings.apiBaseUrl);
    _refreshLocalModels();
  }

  @override
  void didUpdateWidget(covariant SettingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings.apiBaseUrl != widget.settings.apiBaseUrl &&
        _urlController.text.trim() != widget.settings.apiBaseUrl) {
      _urlController.text = widget.settings.apiBaseUrl;
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _refreshLocalModels() async {
    setState(() => _isLoadingModels = true);
    try {
      final dir = await _onnxService.getModelsDirectory();
      final statuses = await _onnxService.inspectInstalledModels();
      if (!mounted) return;
      setState(() {
        _modelsDirPath = dir.path;
        _modelStatuses = statuses;
        _isLoadingModels = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingModels = false);
    }
  }

  void _saveApiUrl() {
    final raw = _urlController.text.trim();
    if (!AppSettings.isValidApiUrl(raw)) {
      setState(() {
        _urlError = '请输入以 http:// 或 https:// 开头的有效地址';
      });
      return;
    }
    setState(() => _urlError = null);
    final normalized = raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
    widget.onSettingsChanged(widget.settings.copyWith(apiBaseUrl: normalized));
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('后端 API 地址已保存到本地')),
    );
  }

  void _restoreDefaultUrl() {
    _urlController.text = AppConstants.defaultApiBaseUrl;
    setState(() {
      _urlError = null;
      _healthReport = null;
    });
    widget.onSettingsChanged(
      widget.settings.copyWith(apiBaseUrl: AppConstants.defaultApiBaseUrl),
    );
  }

  Future<void> _testConnection() async {
    final raw = _urlController.text.trim();
    if (!AppSettings.isValidApiUrl(raw)) {
      setState(() => _urlError = '请输入以 http:// 或 https:// 开头的有效地址');
      return;
    }
    setState(() {
      _urlError = null;
      _isTesting = true;
      _healthReport = null;
    });
    final service = CloudSwapService(apiBaseUrl: raw);
    final report = await service.checkHealth();
    if (!mounted) return;
    setState(() {
      _isTesting = false;
      _healthReport = report;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          const Text(
            '参数与引擎设置',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '所有配置会自动保存到本地 SharedPreferences',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 16),
          _buildEngineModeCard(),
          const SizedBox(height: 14),
          _buildApiConfigCard(),
          const SizedBox(height: 14),
          _buildDefaultsCard(),
          const SizedBox(height: 14),
          _buildOnnxGuideCard(),
        ],
      ),
    );
  }

  Widget _buildEngineModeCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.hub_outlined, color: AppColors.primary, size: 19),
                SizedBox(width: 8),
                Text(
                  '换脸引擎模式',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            RadioGroup<EngineMode>(
              groupValue: widget.settings.engineMode,
              onChanged: (value) {
                if (value != null) {
                  widget.onSettingsChanged(
                    widget.settings.copyWith(engineMode: value),
                  );
                }
              },
              child: Column(
                children: EngineMode.values.map((mode) {
                  final selected = widget.settings.engineMode == mode;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary.withValues(alpha: 0.08)
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    child: RadioListTile<EngineMode>(
                      value: mode,
                      activeColor: AppColors.primary,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                      title: Text(
                        mode.label,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        mode.subtitle,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApiConfigCard() {
    final report = _healthReport;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.dns_outlined, color: AppColors.primary, size: 19),
                SizedBox(width: 8),
                Text(
                  '后端 FastAPI 地址配置',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              '模拟器连本机用 http://10.0.2.2:8000；真机调试请填写电脑局域网 IP（如 http://192.168.1.20:8000）或已部署的 HTTPS 域名。',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 11.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _urlController,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: 'API Base URL',
                hintText: 'http://192.168.1.100:8000',
                errorText: _urlError,
                prefixIcon: const Icon(Icons.link_rounded, size: 18),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _saveApiUrl,
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: const Text('保存地址'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isTesting ? null : _testConnection,
                    icon: _isTesting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          )
                        : const Icon(Icons.network_check_rounded, size: 18),
                    label: const Text('测试连接'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _restoreDefaultUrl,
                child: const Text('恢复默认地址'),
              ),
            ),
            if (report != null) ...[
              const SizedBox(height: 4),
              StatusBanner(
                tone: report.isHealthy
                    ? (report.isDemoMode ? BannerTone.warning : BannerTone.success)
                    : BannerTone.error,
                title: report.summary,
                subtitle: [
                  if (report.latencyMs != null) '延迟 ${report.latencyMs}ms',
                  if (report.serverVersion != null) '版本 ${report.serverVersion}',
                  if (report.modelStatus != null) '引擎 ${report.modelStatus}',
                ].join(' · '),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.tune_rounded, color: AppColors.secondary, size: 19),
                SizedBox(width: 8),
                Text(
                  '默认推理参数',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text(
                  '默认模式',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
                ),
                const Spacer(),
                SegmentedButton<SwapMediaMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: SwapMediaMode.image, label: Text('图片')),
                    ButtonSegment(value: SwapMediaMode.video, label: Text('视频')),
                  ],
                  selected: {widget.settings.mediaMode},
                  onSelectionChanged: (s) => widget.onSettingsChanged(
                    widget.settings.copyWith(mediaMode: s.first),
                  ),
                ),
              ],
            ),
            const Divider(height: 22),
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '默认开启面部高清修复',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '向后端传递 enhance_face=true',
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
                  onChanged: (value) => widget.onSettingsChanged(
                    widget.settings.copyWith(enhanceFace: value),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOnnxGuideCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.memory_rounded, color: AppColors.warning, size: 19),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    '端侧 ONNX 模型引导（预留）',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: '重新扫描',
                  onPressed: _refreshLocalModels,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              '为控制安装包体积（约 25MB），当前发行版预留了 LocalOnnxSwapService 抽象接口与模型检测逻辑，未内置模型权重。',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _modelsDirPath.isEmpty ? '正在读取目录...' : _modelsDirPath,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontFamily: 'monospace',
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: '复制路径',
                    onPressed: _modelsDirPath.isEmpty
                        ? null
                        : () {
                            Clipboard.setData(ClipboardData(text: _modelsDirPath));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('模型目录路径已复制')),
                            );
                          },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (_isLoadingModels)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                ),
              )
            else
              ..._modelStatuses.map(
                (status) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        status.exists
                            ? Icons.check_circle_rounded
                            : Icons.cloud_download_outlined,
                        size: 18,
                        color: status.exists
                            ? AppColors.success
                            : AppColors.textMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${status.spec.displayName} (${status.spec.fileName})',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${status.spec.purpose} · 约 ${status.spec.approxSizeMb} MB',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: (status.exists
                                  ? AppColors.success
                                  : AppColors.textMuted)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          status.exists
                              ? status.formattedActualSize
                              : (status.spec.requiredForBaseSwap ? '必需' : '可选'),
                          style: TextStyle(
                            color: status.exists
                                ? AppColors.success
                                : AppColors.textSecondary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.only(bottom: 6),
              title: Text(
                '开发者接入步骤（ONNX Runtime Flutter）',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              children: [
                Text(
                  '1. 在 app/pubspec.yaml 添加 onnxruntime 与 image 依赖。\n'
                  '2. 下载 FP16 量化模型（det_10g / w600k_r50 / inswapper_128_fp16 / gfpgan_1.4_fp16）并放入上方目录。\n'
                  '3. 在 lib/services/local_onnx_service.dart 中使用 OrtSession 依次执行人脸检测、对齐、特征编码、换脸融合与可选高清修复。\n'
                  '4. 建议在 Android 上启用 NNAPI 或 XNNPACK 加速以提升推理速度。',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
