/// Explicit GPU FP16 opt-in settings for the confined OCR worker.
///
/// The default CPU path does not read these values. Supplying the opt-in
/// flag without a complete, explicit target is an error rather than a
/// silent fallback to CPU or to an automatically selected GPU.
class OcrGpuFp16OptInConfig {
  const OcrGpuFp16OptInConfig({
    required this.deviceIndex,
    required this.dxgiAdapterIndex,
    required this.luid,
  });

  /// EP catalog device index requested by the caller.
  final int deviceIndex;

  /// DXGI adapter enumeration index, distinct from [deviceIndex].
  final int dxgiAdapterIndex;

  /// Decimal DXGI adapter LUID expected by the native DML queue check.
  final String luid;
}

/// Whether the separate local word-difference diagnostic was explicitly
/// enabled. Every other value, including an empty or misspelled value, keeps
/// the diagnostic fail-closed.
bool ocrProductionAbWordsDiagnosticAllowed(Map<String, String> environment) =>
    environment['OCR_WINML_DIAGNOSTIC_WORDS'] == '1';

/// Production A/B never accepts the benchmark-only Job Object override.
bool ocrProductionAbMemoryOverrideAllowed(int? memoryMb) => memoryMb == null;

/// Parses [environment] without touching the process environment.
///
/// Returns null when GPU FP16 was not requested and no GPU target is present.
/// An invalid or incomplete explicit request throws [ArgumentError], so the
/// worker can refuse it instead of silently selecting the CPU path.
OcrGpuFp16OptInConfig? parseOcrGpuFp16OptInConfig(
    Map<String, String> environment) {
  final requested = environment['OCR_WINML_GPU_FP16'];
  final hasGpuTarget = <String>[
    'OCR_WINML_GPU_DEVICE_INDEX',
    'OCR_WINML_DXGI_ADAPTER',
    'OCR_WINML_GPU_LUID',
  ].any(environment.containsKey);
  if (requested == null || requested == '0') {
    if (hasGpuTarget) {
      throw ArgumentError(
          'GPU target settings require OCR_WINML_GPU_FP16=1');
    }
    return null;
  }
  if (requested != '1') {
    throw ArgumentError(
        'OCR_WINML_GPU_FP16 must be 1 when it is present');
  }
  if (environment['OCR_WINML'] != '1') {
    throw ArgumentError(
        'GPU FP16 opt-in requires OCR_WINML=1');
  }
  final deviceIndex =
      int.tryParse(environment['OCR_WINML_GPU_DEVICE_INDEX'] ?? '');
  if (deviceIndex == null || deviceIndex < 0) {
    throw ArgumentError(
        'GPU FP16 opt-in requires a non-negative '
        'OCR_WINML_GPU_DEVICE_INDEX');
  }
  final dxgiAdapterIndex =
      int.tryParse(environment['OCR_WINML_DXGI_ADAPTER'] ?? '');
  if (dxgiAdapterIndex == null || dxgiAdapterIndex < 0) {
    throw ArgumentError(
        'GPU FP16 opt-in requires a non-negative '
        'OCR_WINML_DXGI_ADAPTER');
  }
  final luid = environment['OCR_WINML_GPU_LUID'] ?? '';
  if (!RegExp(r'^(0|[1-9][0-9]*)$').hasMatch(luid)) {
    throw ArgumentError(
        'GPU FP16 opt-in requires a canonical decimal '
        'OCR_WINML_GPU_LUID');
  }
  return OcrGpuFp16OptInConfig(
    deviceIndex: deviceIndex,
    dxgiAdapterIndex: dxgiAdapterIndex,
    luid: luid,
  );
}
