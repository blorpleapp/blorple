import 'dart:convert';

import 'processor_comparison.dart';

/// A device/model compatibility report the user can paste into a GitHub issue.
///
/// Privacy contract: this object is built from an explicit allow-list of
/// facts. It never contains prompts, model output, chat content, file paths,
/// device names, serial numbers or any account identifier, and nothing is sent
/// anywhere. The user copies the text and decides whether to share it.
class CompatibilityReport {
  final DateTime generatedAtUtc;
  final String appVersion;
  final String? androidRelease;
  final String cpuArchitecture;
  final int cpuCores;
  final String? chip;
  final double? totalRamGB;
  final double? availableRamGB;
  final double? freeStorageGB;
  final String? thermalState;
  final String modelName;
  final String? quantization;
  final String backend;
  final String promptType;
  final int timeToFirstTokenMs;
  final double tokensPerSecond;
  final int totalTokens;
  final int totalTimeMs;
  final bool tokenCountsEstimated;
  final List<ProcessorResult> processors;

  const CompatibilityReport({
    required this.generatedAtUtc,
    required this.appVersion,
    this.androidRelease,
    required this.cpuArchitecture,
    required this.cpuCores,
    this.chip,
    this.totalRamGB,
    this.availableRamGB,
    this.freeStorageGB,
    this.thermalState,
    required this.modelName,
    this.quantization,
    required this.backend,
    required this.promptType,
    required this.timeToFirstTokenMs,
    required this.tokensPerSecond,
    required this.totalTokens,
    required this.totalTimeMs,
    required this.tokenCountsEstimated,
    this.processors = const [],
  });

  static const schemaVersion = 1;

  Map<String, Object?> toJson() => {
        'schemaVersion': schemaVersion,
        'generatedAtUtc': generatedAtUtc.toIso8601String(),
        'appVersion': appVersion,
        'androidRelease': androidRelease,
        'device': {
          'cpuArchitecture': cpuArchitecture,
          'cpuCores': cpuCores,
          'chip': chip,
          'totalRamGB': totalRamGB,
          'availableRamGB': availableRamGB,
          'freeStorageGB': freeStorageGB,
          'thermalState': thermalState,
        },
        'model': {
          'name': modelName,
          'quantization': quantization,
          'backend': backend,
        },
        'run': {
          'promptType': promptType,
          'timeToFirstTokenMs': timeToFirstTokenMs,
          'tokensPerSecond': tokensPerSecond,
          'totalTokens': totalTokens,
          'totalTimeMs': totalTimeMs,
          'tokenCountsEstimated': tokenCountsEstimated,
        },
        if (processors.isNotEmpty)
          'processors': [
            for (final result in processors)
              {
                'requested': result.requested.name,
                'used': result.used?.name,
                'tokensPerSecond': result.tokensPerSecond,
                'slowestTokensPerSecond': result.slowestTokensPerSecond,
                'firstWordMs': result.firstWordMs,
                'readyMs': result.readyMs,
                'peakMemoryBytes': result.peakMemoryBytes,
                'batteryStartC': result.batteryStartC,
                'batteryEndC': result.batteryEndC,
                'thermalState': result.thermalState,
                'answeredCorrectly': result.answeredCorrectly,
                'ran': result.error == null,
              },
          ],
      };

  String toJsonString() => const JsonEncoder.withIndent('  ').convert(toJson());

  /// Markdown for a GitHub issue. Unmeasured values say so explicitly.
  String toMarkdown() {
    String gib(double? value) =>
        value == null ? 'not measured' : '${value.toStringAsFixed(2)} GiB';
    final tokens = tokenCountsEstimated
        ? '$totalTokens tokens (estimated from text length)'
        : '$totalTokens tokens (runtime-measured)';
    return '''
### Blorple compatibility report

- **App version:** $appVersion
- **Android:** ${androidRelease ?? 'not recorded'}
- **CPU:** $cpuArchitecture, $cpuCores cores${chip == null ? '' : ', $chip'}
- **RAM:** ${gib(totalRamGB)} total, ${gib(availableRamGB)} available at test time
- **Free storage:** ${gib(freeStorageGB)}
- **Thermal state:** ${thermalState ?? 'not available'}

**Model:** $modelName${quantization == null ? '' : ' ($quantization)'}
**Backend:** $backend

**Result ($promptType):**
- Time to first token: $timeToFirstTokenMs ms
- Output speed: ${tokensPerSecond.toStringAsFixed(1)} tokens/s
- $tokens in ${(totalTimeMs / 1000).toStringAsFixed(2)} s
${_processorTable()}
_Generated on-device ${generatedAtUtc.toIso8601String()}. Contains no prompts, outputs or personal identifiers. Speed figures are from one run and are not a benchmark._
''';
  }

  /// The same model on each processor. An error text could name a file, so
  /// only the fact that it did not run goes in.
  String _processorTable() {
    if (processors.isEmpty) return '';
    final rows = StringBuffer('''

| Processor | Ran on | Tokens/s | Slowest | First word | Ready in | App memory | Battery | Heat | Correct answer |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- | --- | --- |
''');
    for (final result in processors) {
      final asked = result.requested.name.toUpperCase();
      if (result.error != null) {
        rows.writeln('| $asked | did not run | | | | | | | | |');
        continue;
      }
      String degrees(double? value) => value?.toStringAsFixed(1) ?? '?';
      rows.writeln(
        '| $asked | ${result.used?.name.toUpperCase() ?? 'unknown'} '
        '| ${result.tokensPerSecond.toStringAsFixed(1)} '
        '| ${result.slowestTokensPerSecond.toStringAsFixed(1)} '
        '| ${(result.firstWordMs / 1000).toStringAsFixed(1)} s '
        '| ${(result.readyMs / 1000).toStringAsFixed(1)} s '
        '| ${(result.peakMemoryBytes / 1e9).toStringAsFixed(1)} GB '
        '| ${degrees(result.batteryStartC)} to ${degrees(result.batteryEndC)} C '
        '| ${result.thermalState ?? 'not available'} '
        '| ${result.answeredCorrectly ? 'yes' : 'no'} |',
      );
    }
    return rows.toString();
  }
}
