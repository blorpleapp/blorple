import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:pocketllm_lite/core/constants/app_constants.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_message.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_session.dart';
import 'package:pocketllm_lite/services/remote_provider_registry.dart';
import 'package:pocketllm_lite/services/remote_usage.dart';
import 'package:pocketllm_lite/services/storage_service.dart';
import 'package:pocketllm_lite/services/voice_reply_utils.dart';

void main() {
  test('ChatMessage copies remoteUsage through copyWith and ReplyVersion', () {
    const usage1 = RemoteUsage(
      promptTokens: 100,
      completionTokens: 40,
      reportedCostUsd: 0.001,
    );
    const usage2 = RemoteUsage(
      promptTokens: 120,
      completionTokens: 60,
      cachedTokens: 20,
      reasoningTokens: 10,
      reportedCostUsd: 0.002,
    );

    final first = ChatMessage(
      role: 'assistant',
      content: 'First answer',
      timestamp: DateTime.utc(2026, 12, 22, 10, 0),
      tokensPerSecond: 25.0,
      remoteUsage: usage1.encode(),
    );
    expect(first.decodedRemoteUsage, usage1);
    expect(first.copyWith(content: 'Edited').decodedRemoteUsage, usage1);
    expect(first.copyWith(remoteUsage: null).decodedRemoteUsage, isNull);

    final second = ChatMessage(
      role: 'assistant',
      content: 'Second answer',
      timestamp: DateTime.utc(2026, 12, 22, 10, 1),
      tokensPerSecond: 30.0,
      remoteUsage: usage2.encode(),
    );

    final combined = first.withAddedVersion(second);
    expect(combined.decodedRemoteUsage, usage2);

    final backToFirst = combined.switchToVersion(0);
    expect(backToFirst.decodedRemoteUsage, usage1);

    final afterDelete = backToFirst.deleteActiveVersion();
    expect(afterDelete.decodedRemoteUsage, usage2);
  });

  test('RemoteProviderConfig JSON round-trips optional token prices', () {
    const config = RemoteProviderConfig(
      id: 'p1',
      name: 'Provider',
      baseUrl: 'https://api.example.com',
      modelId: 'm1',
      inputPricePerMillion: 0.5,
      outputPricePerMillion: 1.5,
    );
    final decoded = RemoteProviderConfig.fromJson(config.toJson());
    expect(decoded.inputPricePerMillion, 0.5);
    expect(decoded.outputPricePerMillion, 1.5);

    const noPrice = RemoteProviderConfig(
      id: 'p2',
      name: 'Provider 2',
      baseUrl: 'https://api.example.com',
      modelId: 'm2',
    );
    final decodedNoPrice = RemoteProviderConfig.fromJson(noPrice.toJson());
    expect(decodedNoPrice.inputPricePerMillion, isNull);
    expect(decodedNoPrice.outputPricePerMillion, isNull);
  });

  test(
      'StorageService persists ChatMessage.remoteUsage, backs up voice settings, and merges ledger on restore without doubling',
      () async {
    final dir = await Directory.systemTemp.createTemp('blorple_usage_test_');
    try {
      final storage = StorageService();
      await storage.init(testPath: dir.path);

      const usage = RemoteUsage(
        promptTokens: 200,
        completionTokens: 80,
        cachedTokens: 50,
        reasoningTokens: 10,
        reportedCostUsd: 0.003,
      );
      final session = ChatSession(
        id: 'chat-1',
        title: 'Remote test',
        model: 'remote::openrouter::model-a',
        createdAt: DateTime.utc(2026, 12, 22),
        messages: [
          ChatMessage(
            role: 'user',
            content: 'Hi',
            timestamp: DateTime.utc(2026, 12, 22, 12, 0),
          ),
          ChatMessage(
            role: 'assistant',
            content: 'Hello',
            timestamp: DateTime.utc(2026, 12, 22, 12, 1),
            remoteUsage: usage.encode(),
          ),
        ],
      );
      await storage.saveChatSession(session, log: false);

      // Voice settings persisted and exported.
      await storage.saveSetting(AppConstants.voiceAutoReadKey, true);
      await storage.saveSetting(
        AppConstants.voiceSelectionKey,
        VoiceChoice.system(
          name: 'en-local',
          locale: 'en-US',
          networkRequired: false,
        ).encode(),
      );
      await storage.saveSetting(AppConstants.voiceSpeedKey, 1.3);

      // Ledger entry recorded.
      final store = RemoteUsageLedgerStore(storage);
      await store.record(
        RemoteUsageRecord(
          providerId: 'openrouter',
          modelId: 'model-a',
          timestamp: DateTime(2026, 12, 22),
          usage: usage,
        ),
      );

      final exported = storage.exportBackupData();
      final exportedSettings =
          Map<String, dynamic>.from(exported['settings'] as Map);
      expect(exportedSettings[AppConstants.voiceAutoReadKey], isTrue);
      expect(exportedSettings[AppConstants.voiceSpeedKey], 1.3);
      expect(
        exportedSettings.containsKey(AppConstants.remoteUsageLedgerKey),
        isTrue,
      );

      // Restore the exact same backup twice: counts must NOT double.
      await storage.restoreBackupDataAtomically(exported);
      await storage.restoreBackupDataAtomically(exported);

      final restoredChat = storage.getChatSession('chat-1')!;
      expect(restoredChat.messages.last.decodedRemoteUsage, usage);

      final restoredBucket = store.load().months['2026-12']!.single;
      expect(restoredBucket.requests, 1);
      expect(restoredBucket.promptTokens, 200);
      expect(restoredBucket.completionTokens, 80);
      expect(restoredBucket.reportedCostUsd, closeTo(0.003, 1e-9));

      // JSON import also merges by max per cell without doubling.
      await storage.importData(exported);
      final afterImport = store.load().months['2026-12']!.single;
      expect(afterImport.requests, 1);
      expect(afterImport.promptTokens, 200);
    } finally {
      await Hive.close();
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    }
  });
}
