import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/device_model_fit_service.dart';
import 'package:pocketllm_lite/services/device_spec_service.dart';

void main() {
  const service = DeviceModelFitService();

  DeviceHardwareProfile profile({
    double? totalRamGB,
    double? availableRamGB,
    String cpuArchitecture = 'arm64-v8a, armeabi-v7a',
    int cpuCores = 8,
  }) =>
      DeviceHardwareProfile(
        totalRamGB: totalRamGB,
        availableRamGB: availableRamGB,
        cpuArchitecture: cpuArchitecture,
        cpuCores: cpuCores,
        hasGpuAcceleration: null,
        availableStorageGB: 32.0,
        thermalState: 'none',
      );

  group('estimatePreDownloadFit', () {
    test('unknown model size always returns unknown and never fits', () {
      final phone = profile(totalRamGB: 12.0, availableRamGB: 8.0);

      final nullSize = service.estimatePreDownloadFit(
        profile: phone,
        sizeBytes: null,
        modelName: 'Unknown Size HF Repo',
      );
      final zeroSize = service.estimatePreDownloadFit(
        profile: phone,
        sizeBytes: 0,
        modelName: 'Zero Size Model',
      );

      expect(nullSize.status, PreDownloadFitStatus.unknown);
      expect(nullSize.fitsPhone, isFalse);
      expect(zeroSize.status, PreDownloadFitStatus.unknown);
      expect(zeroSize.fitsPhone, isFalse);
    });

    test('unknown device RAM or null profile always returns unknown', () {
      final noRam = profile(totalRamGB: null, availableRamGB: null);

      final fromNoRam = service.estimatePreDownloadFit(
        profile: noRam,
        sizeBytes: 400 * 1024 * 1024,
        modelName: 'Qwen3 0.6B',
      );
      final fromNullProfile = service.estimatePreDownloadFit(
        profile: null,
        sizeBytes: 400 * 1024 * 1024,
        modelName: 'Qwen3 0.6B',
      );

      expect(fromNoRam.status, PreDownloadFitStatus.unknown);
      expect(fromNoRam.fitsPhone, isFalse);
      expect(fromNullProfile.status, PreDownloadFitStatus.unknown);
      expect(fromNullProfile.fitsPhone, isFalse);
    });

    test('classifies small, tight, and oversized models using device RAM', () {
      final phone4Gb = profile(totalRamGB: 4.0, availableRamGB: 2.5);

      final small = service.estimatePreDownloadFit(
        profile: phone4Gb,
        sizeBytes: 400 * 1024 * 1024,
        modelName: 'Qwen3 0.6B',
      );
      final tight = service.estimatePreDownloadFit(
        profile: phone4Gb,
        sizeBytes: 2500 * 1024 * 1024,
        modelName: 'Qwen3 4B',
      );
      final tooLarge = service.estimatePreDownloadFit(
        profile: phone4Gb,
        sizeBytes: 4200 * 1024 * 1024,
        modelName: 'Large 7B',
      );

      expect(small.status, PreDownloadFitStatus.fits);
      expect(small.fitsPhone, isTrue);
      expect(small.estimatedRamGb, isNotNull);

      expect(tight.status, PreDownloadFitStatus.tight);
      expect(tight.fitsPhone, isFalse);

      expect(tooLarge.status, PreDownloadFitStatus.tooLarge);
      expect(tooLarge.fitsPhone, isFalse);
    });

    test('marks browser -web.litertlm variants as incompatible tooLarge', () {
      final phone = profile(totalRamGB: 12.0, availableRamGB: 8.0);
      final result = service.estimatePreDownloadFit(
        profile: phone,
        sizeBytes: 500 * 1024 * 1024,
        modelName: 'Gemma Web',
        filePath: 'gemma-4-web.litertlm',
      );

      expect(result.status, PreDownloadFitStatus.tooLarge);
      expect(result.isIncompatibleFormat, isTrue);
      expect(result.fitsPhone, isFalse);
    });

    test('comparePreDownloadFit sorts fits, tight, tooLarge, then unknown', () {
      final phone = profile(totalRamGB: 6.0, availableRamGB: 4.0);
      final items = <(String, int?, PreDownloadFitResult)>[
        (
          'unknown',
          null,
          service.estimatePreDownloadFit(profile: phone, sizeBytes: null),
        ),
        (
          'tooLarge',
          6 * 1024 * 1024 * 1024,
          service.estimatePreDownloadFit(
            profile: phone,
            sizeBytes: 6 * 1024 * 1024 * 1024,
          ),
        ),
        (
          'fits',
          800 * 1024 * 1024,
          service.estimatePreDownloadFit(
            profile: phone,
            sizeBytes: 800 * 1024 * 1024,
          ),
        ),
      ];

      items.sort(
        (a, b) => service.comparePreDownloadFit(
          aFit: a.$3,
          aSizeBytes: a.$2,
          bFit: b.$3,
          bSizeBytes: b.$2,
          profile: phone,
        ),
      );

      expect(items.map((e) => e.$1).toList(), ['fits', 'tooLarge', 'unknown']);
    });
  });

  group('DeviceAbiRuntimeSupport', () {
    test('arm64-v8a supports both llama.cpp and Cactus', () {
      final support = DeviceAbiRuntimeSupport.fromCpuArchitecture(
        'arm64-v8a, armeabi-v7a, armeabi',
      );
      expect(support.supportsAnyLocalRuntime, isTrue);
      expect(support.supportsLlamaCpp, isTrue);
      expect(support.supportsCactus, isTrue);
      expect(support.supportsRuntime(LocalModelRuntimeKind.gguf), isTrue);
      expect(support.supportsRuntime(LocalModelRuntimeKind.cactus), isTrue);
    });

    test('32-bit armeabi-v7a lacks both local runtimes', () {
      final support = DeviceAbiRuntimeSupport.fromCpuArchitecture(
        'armeabi-v7a, armeabi',
      );
      expect(support.supportsAnyLocalRuntime, isFalse);
      expect(support.supportsLlamaCpp, isFalse);
      expect(support.supportsCactus, isFalse);
      expect(support.supportsRuntime(LocalModelRuntimeKind.gguf), isFalse);
      expect(support.supportsRuntime(LocalModelRuntimeKind.cactus), isFalse);
    });

    test('x86_64 emulator supports llama.cpp GGUF but lacks Cactus', () {
      final support =
          DeviceAbiRuntimeSupport.fromCpuArchitecture('x86_64, x86');
      expect(support.supportsAnyLocalRuntime, isTrue);
      expect(support.supportsLlamaCpp, isTrue);
      expect(support.supportsCactus, isFalse);
      expect(support.supportsRuntime(LocalModelRuntimeKind.gguf), isTrue);
      expect(support.supportsRuntime(LocalModelRuntimeKind.cactus), isFalse);
    });

    test('desktop host ABIs remain supported with no regression', () {
      final win = DeviceAbiRuntimeSupport.fromCpuArchitecture('windows_x64');
      final linux = DeviceAbiRuntimeSupport.fromCpuArchitecture('linux_x64');
      expect(win.supportsLlamaCpp, isTrue);
      expect(win.supportsCactus, isTrue);
      expect(linux.supportsLlamaCpp, isTrue);
      expect(linux.supportsCactus, isTrue);
    });
  });
}
