class MediaAsset {
  const MediaAsset({
    required this.path,
    required this.isVideo,
    required this.fileName,
    required this.sizeBytes,
  });

  final String path;
  final bool isVideo;
  final String fileName;
  final int sizeBytes;

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}
