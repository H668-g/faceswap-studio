enum SwapErrorType {
  noNetwork,
  timeout,
  invalidServerUrl,
  noFaceInSource,
  noFaceInTarget,
  unsupportedFormat,
  fileTooLarge,
  serverError,
  cancelled,
  localModelNotReady,
  permissionDenied,
  unknown,
}

class SwapException implements Exception {
  const SwapException({
    required this.type,
    required this.message,
    this.suggestion,
    this.statusCode,
  });

  final SwapErrorType type;
  final String message;
  final String? suggestion;
  final int? statusCode;

  bool get isRetryable =>
      type == SwapErrorType.noNetwork ||
      type == SwapErrorType.timeout ||
      type == SwapErrorType.serverError;

  bool get shouldOpenSettings =>
      type == SwapErrorType.invalidServerUrl ||
      type == SwapErrorType.noNetwork ||
      type == SwapErrorType.localModelNotReady;

  @override
  String toString() {
    final buffer = StringBuffer(message);
    if (suggestion != null && suggestion!.isNotEmpty) {
      buffer.write(' ($suggestion)');
    }
    return buffer.toString();
  }
}
