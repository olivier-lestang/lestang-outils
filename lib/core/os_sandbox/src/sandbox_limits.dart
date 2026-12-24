/* Optional resource limits of the shared OS sandbox.
    */

/// The smallest memory ceiling accepted from a caller, in MiB.
const int minSandboxMemoryMb = 64;

/// The largest memory ceiling accepted from a caller, in MiB.
const int maxSandboxMemoryMb = 65536;

/// Validates an optional Job Object memory ceiling.
/// Null keeps the platform default of the worker.
int? validateSandboxMemoryMb(int? value) {
  if (value == null) return null;
  if (value < minSandboxMemoryMb || value > maxSandboxMemoryMb) {
    throw ArgumentError.value(value, 'memoryMb',
        'must be between $minSandboxMemoryMb and $maxSandboxMemoryMb MiB');
  }
  return value;
}
