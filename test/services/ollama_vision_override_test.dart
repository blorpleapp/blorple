import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:pocketllm_lite/core/constants/app_constants.dart';
import 'package:pocketllm_lite/features/cloud_backup/data/cloud_collections.dart';
import 'package:pocketllm_lite/models/model_manifest.dart';
import 'package:pocketllm_lite/services/ollama_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

void main() {
  late Directory hiveDir;
  late StorageService storage;

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('blorple_ollama_vision_');
    storage = StorageService();
    await storage.init(testPath: hiveDir.path);
  });

  tearDown(() async {
    await Hive.close();
    if (await hiveDir.exists()) {
      await hiveDir.delete(recursive: true);
    }
  });

  test('fails closed by default and persists per-model override cleanly',
      () async {
    expect(OllamaVisionOverride.isEnabled(storage, 'llava:latest'), isFalse);

    await storage.saveSetting(
      '${AppConstants.modelSettingsPrefixKey}llava:latest',
      {'temperature': 0.5, 'systemPrompt': 'Be concise'},
    );

    await OllamaVisionOverride.setEnabled(storage, 'llava:latest', true);
    expect(OllamaVisionOverride.isEnabled(storage, 'llava:latest'), isTrue);
    expect(OllamaVisionOverride.isEnabled(storage, 'llama3:8b'), isFalse);

    final saved = storage.getSetting(
      '${AppConstants.modelSettingsPrefixKey}llava:latest',
    ) as Map;
    expect(saved['temperature'], 0.5);
    expect(saved['systemPrompt'], 'Be concise');
    expect(saved[OllamaVisionOverride.settingField], isTrue);

    await OllamaVisionOverride.setEnabled(storage, 'llava:latest', false);
    expect(OllamaVisionOverride.isEnabled(storage, 'llava:latest'), isFalse);
  });

  test('round-trips through encrypted backup export/restore and cloud settings',
      () async {
    await OllamaVisionOverride.setEnabled(storage, 'llama3.2-vision:11b', true);
    final key = '${AppConstants.modelSettingsPrefixKey}llama3.2-vision:11b';
    final rawSetting = storage.getSetting(key);

    expect(CloudSettings.accepts(key, rawSetting), isTrue);

    final exported = storage.exportBackupData();
    final exportedSettings =
        Map<String, dynamic>.from(exported['settings'] as Map);
    expect(exportedSettings[key], isA<Map>());
    expect(
      (exportedSettings[key] as Map)[OllamaVisionOverride.settingField],
      isTrue,
    );

    await OllamaVisionOverride.setEnabled(
        storage, 'llama3.2-vision:11b', false);
    expect(
      OllamaVisionOverride.isEnabled(storage, 'llama3.2-vision:11b'),
      isFalse,
    );

    await storage.restoreBackupDataAtomically(exported);
    expect(
      OllamaVisionOverride.isEnabled(storage, 'llama3.2-vision:11b'),
      isTrue,
    );
  });

  test('does not mutate on-device ModelManifest vision truth', () async {
    final manifest = ModelManifest(
      id: 'qwen3-0.6b-q4_k_m',
      displayName: 'Qwen3 0.6B',
      source: 'local-import',
      fileSizeBytes: 396705472,
      supportsVision: false,
      status: ModelSupportStatus.tested,
      lastVerified: DateTime.utc(2026, 12, 1),
    );
    await storage.saveSetting(
      AppConstants.modelManifestRegistryKey,
      [manifest.toJson()],
    );

    await OllamaVisionOverride.setEnabled(storage, 'qwen3-0.6b-q4_k_m', true);

    final manifests =
        storage.getSetting(AppConstants.modelManifestRegistryKey) as List;
    final restored = ModelManifest.fromJson(
      Map<String, dynamic>.from(manifests.single as Map),
    );
    expect(restored.supportsVision, isFalse);
  });
}
