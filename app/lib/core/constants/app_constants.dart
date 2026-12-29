class OnnxModelSpec {
  const OnnxModelSpec({
    required this.id,
    required this.fileName,
    required this.displayName,
    required this.purpose,
    required this.approxSizeMb,
    required this.requiredForBaseSwap,
    required this.inputShape,
  });

  final String id;
  final String fileName;
  final String displayName;
  final String purpose;
  final int approxSizeMb;
  final bool requiredForBaseSwap;
  final String inputShape;
}

class AppConstants {
  AppConstants._();

  static const String appName = 'FaceSwap Studio';
  static const String appVersion = '1.0.0';
  static const String appBuildLabel = 'Open Source · Android';
  static const String licenseName = 'MIT License';
  static const String repositoryHint = 'https://github.com/H668-g/faceswap-studio';

  /// Default FastAPI backend URL (Android emulator maps host localhost to 10.0.2.2).
  static const String defaultApiBaseUrl = 'http://10.0.2.2:8000';

  /// Target album name when saving images/videos via `gal`.
  static const String galleryAlbumName = 'FaceSwapStudio';

  /// Subfolder under app documents directory for future ONNX Runtime models.
  static const String onnxModelsFolderName = 'onnx_models';

  // SharedPreferences keys
  static const String prefEngineMode = 'engine_mode';
  static const String prefMediaMode = 'media_mode';
  static const String prefEnhanceFace = 'enhance_face';
  static const String prefApiBaseUrl = 'api_base_url';
  static const String prefDisclaimerAccepted = 'disclaimer_accepted_v1';

  /// Maximum upload sizes validated client-side before sending to backend.
  static const int maxImageSizeBytes = 25 * 1024 * 1024; // 25 MB
  static const int maxVideoSizeBytes = 150 * 1024 * 1024; // 150 MB

  static const String disclaimerTitle = '合规使用与免责声明';

  static const List<String> disclaimerPoints = [
    '本应用仅限娱乐、技术学习、影视创意与获得明确合法授权的素材使用。',
    '严禁将本工具用于伪造他人身份、诈骗、诽谤、侵犯肖像权/隐私权、生成色情低俗或任何违法违规内容。',
    '使用本应用上传和处理的图片/视频均需由使用者本人确保拥有合法授权；涉及第三方肖像请提前征得明确同意。',
    '若使用自建或第三方云端 FastAPI 后端服务，请确保知悉并信任对应服务端的数据隐私与留存策略。',
    '开发者不对使用者因不当使用或违反当地法律法规而产生的任何直接或间接后果承担法律责任。',
  ];

  /// Reserved on-device ONNX Runtime model manifest (for future offline inference).
  static const List<OnnxModelSpec> onnxModelSpecs = [
    OnnxModelSpec(
      id: 'detector',
      fileName: 'det_10g.onnx',
      displayName: 'SCRFD 人脸检测',
      purpose: '定位图像中的人脸边界框与 5 点关键点',
      approxSizeMb: 17,
      requiredForBaseSwap: true,
      inputShape: '1×3×640×640',
    ),
    OnnxModelSpec(
      id: 'recognizer',
      fileName: 'w600k_r50.onnx',
      displayName: 'ArcFace 身份编码',
      purpose: '提取源人脸 512 维特征向量',
      approxSizeMb: 174,
      requiredForBaseSwap: true,
      inputShape: '1×3×112×112',
    ),
    OnnxModelSpec(
      id: 'swapper',
      fileName: 'inswapper_128_fp16.onnx',
      displayName: 'InSwapper 换脸主模型',
      purpose: '将源身份特征融合至对齐后的目标人脸',
      approxSizeMb: 277,
      requiredForBaseSwap: true,
      inputShape: '1×3×128×128 + 1×512',
    ),
    OnnxModelSpec(
      id: 'enhancer',
      fileName: 'gfpgan_1.4_fp16.onnx',
      displayName: 'GFPGAN 面部高清修复',
      purpose: '可选：对换脸区域进行 512×512 超分与细节恢复',
      approxSizeMb: 175,
      requiredForBaseSwap: false,
      inputShape: '1×3×512×512',
    ),
  ];
}
