import 'package:hive_ce/hive_ce.dart';
import 'chat_message.dart';
import 'sampler_settings.dart';

part 'chat_session.g.dart';

@HiveType(typeId: 1)
class ChatSession {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final String model;

  @HiveField(3)
  final List<ChatMessage> messages;

  @HiveField(4)
  final DateTime createdAt;

  @HiveField(5)
  final String? systemPrompt;

  @HiveField(6)
  final double? temperature;

  @HiveField(7)
  final double? topP;

  @HiveField(8)
  final int? topK;

  @HiveField(9)
  final String? systemPromptId;

  @HiveField(10)
  final String? projectId;

  @HiveField(11)
  final double? minP;

  @HiveField(12)
  final double? repeatPenalty;

  @HiveField(13)
  final double? presencePenalty;

  @HiveField(14)
  final double? frequencyPenalty;

  @HiveField(15)
  final int? seed;

  @HiveField(16)
  final int? maxTokens;

  /// Per-chat lorebook toggles (`bookId -> true/false`). Books not listed
  /// inherit their state from the active persona's linked lorebooks.
  @HiveField(17)
  final Map<String, bool>? lorebookOverrides;

  /// Whether this chat answers from the Knowledge Base. Null means off.
  @HiveField(18)
  final bool? useRag;

  /// Whether this chat may use tools. Null means on.
  @HiveField(19)
  final bool? useTools;

  ChatSession({
    required this.id,
    required this.title,
    required this.model,
    required this.messages,
    required this.createdAt,
    this.systemPrompt,
    this.temperature,
    this.topP,
    this.topK,
    this.systemPromptId,
    this.projectId,
    this.minP,
    this.repeatPenalty,
    this.presencePenalty,
    this.frequencyPenalty,
    this.seed,
    this.maxTokens,
    this.lorebookOverrides,
    this.useRag,
    this.useTools,
  });

  SamplerSettings get samplerSettings => SamplerSettings(
        temperature: temperature,
        topP: topP,
        topK: topK,
        minP: minP,
        repeatPenalty: repeatPenalty,
        presencePenalty: presencePenalty,
        frequencyPenalty: frequencyPenalty,
        seed: seed,
        maxTokens: maxTokens,
      );

  ChatSession copyWith({
    String? id,
    String? title,
    String? model,
    List<ChatMessage>? messages,
    DateTime? createdAt,
    Object? systemPrompt = _chatSessionUnset,
    Object? temperature = _chatSessionUnset,
    Object? topP = _chatSessionUnset,
    Object? topK = _chatSessionUnset,
    Object? systemPromptId = _chatSessionUnset,
    Object? projectId = _chatSessionUnset,
    Object? minP = _chatSessionUnset,
    Object? repeatPenalty = _chatSessionUnset,
    Object? presencePenalty = _chatSessionUnset,
    Object? frequencyPenalty = _chatSessionUnset,
    Object? seed = _chatSessionUnset,
    Object? maxTokens = _chatSessionUnset,
    Object? lorebookOverrides = _chatSessionUnset,
    bool? useRag,
    bool? useTools,
  }) {
    return ChatSession(
      id: id ?? this.id,
      title: title ?? this.title,
      model: model ?? this.model,
      messages: messages ?? this.messages,
      createdAt: createdAt ?? this.createdAt,
      systemPrompt: identical(systemPrompt, _chatSessionUnset)
          ? this.systemPrompt
          : systemPrompt as String?,
      temperature: identical(temperature, _chatSessionUnset)
          ? this.temperature
          : temperature as double?,
      topP: identical(topP, _chatSessionUnset) ? this.topP : topP as double?,
      topK: identical(topK, _chatSessionUnset) ? this.topK : topK as int?,
      systemPromptId: identical(systemPromptId, _chatSessionUnset)
          ? this.systemPromptId
          : systemPromptId as String?,
      projectId: identical(projectId, _chatSessionUnset)
          ? this.projectId
          : projectId as String?,
      minP: identical(minP, _chatSessionUnset) ? this.minP : minP as double?,
      repeatPenalty: identical(repeatPenalty, _chatSessionUnset)
          ? this.repeatPenalty
          : repeatPenalty as double?,
      presencePenalty: identical(presencePenalty, _chatSessionUnset)
          ? this.presencePenalty
          : presencePenalty as double?,
      frequencyPenalty: identical(frequencyPenalty, _chatSessionUnset)
          ? this.frequencyPenalty
          : frequencyPenalty as double?,
      seed: identical(seed, _chatSessionUnset) ? this.seed : seed as int?,
      maxTokens: identical(maxTokens, _chatSessionUnset)
          ? this.maxTokens
          : maxTokens as int?,
      lorebookOverrides: identical(lorebookOverrides, _chatSessionUnset)
          ? this.lorebookOverrides
          : lorebookOverrides as Map<String, bool>?,
      useRag: useRag ?? this.useRag,
      useTools: useTools ?? this.useTools,
    );
  }
}

const Object _chatSessionUnset = Object();
