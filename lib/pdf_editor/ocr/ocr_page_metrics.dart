/* Sanitised, structured diagnostics for one interactive OCR page.
   The worker log is a performance record, not a transcript: it never
   carries recognised words, a full document path, an adapter LUID or a
   process identifier. Keep every field allow-listed here. */
import 'dart:convert' show jsonEncode;

/// Keeps only the final file name. A Windows path and a POSIX path have the
/// same result; control characters cannot forge another log line.
String ocrDocumentLogName(String? value) {
  if (value == null || value.isEmpty) return 'unknown';
  final normalized = value.replaceAll('\\', '/');
  final name = normalized.split('/').last;
  final safe = name.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '_');
  if (safe.isEmpty || safe == '.' || safe == '..') return 'unknown';
  return safe.length > 160 ? safe.substring(0, 160) : safe;
}

/// Provider diagnostics without adapter identifiers or error strings.
Map<String, dynamic> ocrProviderLog(Map<String, dynamic>? info) {
  if (info == null) return <String, dynamic>{'status': 'unavailable'};
  const keys = <String>[
    'requested_provider',
    'actual_provider',
    'gpu_fp16_opt_in',
    'device_index',
    'gpu_device_source',
    'dxgi_adapter',
    'det_dml_nodes',
    'rec_dml_nodes',
    'det_cpu_nodes',
    'rec_cpu_nodes',
    'det_total_nodes',
    'rec_total_nodes',
  ];
  final out = <String, dynamic>{
    'status': info['status'] is String ? info['status'] as String : 'ok',
  };
  for (final key in keys) {
    final value = info[key];
    if (value is num || value is String || value is bool) {
      out[key] = value;
    }
  }
  return out;
}

Map<String, dynamic> _ocrVramSegmentLog(Object? value) {
  if (value is! Map<dynamic, dynamic>) {
    return <String, dynamic>{'status': 'unavailable'};
  }
  final out = <String, dynamic>{};
  final status = value['status'];
  out['status'] = status is String ? status : 'unknown';
  const keys = <String>[
    'usageBytes',
    'budgetBytes',
    'availableForReservationBytes',
    'currentReservationBytes',
  ];
  for (final key in keys) {
    final field = value[key];
    if (field is num) out[key] = field;
  }
  return out;
}

/// DXGI snapshots are process/adapter scoped. They are not a system-wide GPU
/// utilisation counter, and identifiers and error text stay out of the log.
Map<String, dynamic> ocrVramLog(Map<String, dynamic>? info) {
  if (info == null) {
    return <String, dynamic>{'status': 'not_applicable'};
  }
  final out = <String, dynamic>{
    'status': info['status'] is String ? info['status'] as String : 'unknown',
    'scope': info['scope'] is String ? info['scope'] as String : 'unknown',
    'attribution':
        info['attribution'] is String ? info['attribution'] as String : 'unknown',
  };
  const keys = <String>[
    'nodeIndex',
    'd3dNodeCount',
    'adapterIndex',
  ];
  for (final key in keys) {
    final value = info[key];
    if (value is num) out[key] = value;
  }
  final nodeStatus = info['nodeIndexStatus'];
  if (nodeStatus is String) out['nodeIndexStatus'] = nodeStatus;
  out['local'] = _ocrVramSegmentLog(info['local']);
  out['nonLocal'] = _ocrVramSegmentLog(info['nonLocal']);
  return out;
}

/// One JSON value per page makes the worker log machine-readable after the
/// timestamp prefix written by wlog.
String ocrPageMetricsJson(Map<String, dynamic> metrics) => jsonEncode(metrics);
