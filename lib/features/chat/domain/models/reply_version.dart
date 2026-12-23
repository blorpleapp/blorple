import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../../services/remote_usage.dart';
import 'chat_message.dart';
import 'message_citation.dart';
import 'reply_fallback.dart';
import 'tool_call_record.dart';

/// Maximum number of reply versions kept on a single assistant message.
const int maxReplyVersions = 10;

/// One saved version of an assistant reply.
///
/// The currently active version always lives directly on [ChatMessage]'s own
/// fields so existing readers (context, search, export, TTS) continue working
/// unchanged. Other versions are stored as encoded [ReplyVersion] JSON strings
/// in `ChatMessage.versions`.
class ReplyVersion {
  final String content;
  final String? thinkingContent;
  final List<String>? citations;
  final List<String>? toolCalls;
  final double? tokensPerSecond;
  final DateTime timestamp;
  final String? modelId;
  final String? avatarSeed;
  final String? remoteUsage;
  final String? fallback;

  ReplyVersion({
    required this.content,
    required this.timestamp,
    this.thinkingContent,
    List<String>? citations,
    List<String>? toolCalls,
    this.tokensPerSecond,
    this.modelId,
    this.avatarSeed,
    this.remoteUsage,
    this.fallback,
  })  : citations = citations != null ? List.unmodifiable(citations) : null,
        toolCalls = toolCalls != null ? List.unmodifiable(toolCalls) : null;

  factory ReplyVersion.fromMessage(ChatMessage message, {String? modelId}) {
    return ReplyVersion(
      content: message.content,
      timestamp: message.timestamp,
      thinkingContent: message.thinkingContent,
      citations: message.citations,
      toolCalls: message.toolCalls,
      tokensPerSecond: message.tokensPerSecond,
      modelId: modelId,
      avatarSeed: message.avatarSeed,
      remoteUsage: message.remoteUsage,
      fallback: message.fallback,
    );
  }

  Map<String, dynamic> toJson() => {
        'content': content,
        'timestamp': timestamp.toIso8601String(),
        if (thinkingContent != null) 'thinkingContent': thinkingContent,
        if (citations != null) 'citations': citations,
        if (toolCalls != null) 'toolCalls': toolCalls,
        if (tokensPerSecond != null) 'tokensPerSecond': tokensPerSecond,
        if (modelId != null) 'modelId': modelId,
        if (avatarSeed != null) 'avatarSeed': avatarSeed,
        if (remoteUsage != null) 'remoteUsage': remoteUsage,
        if (fallback != null) 'fallback': fallback,
      };

  String encode() => jsonEncode(toJson());

  /// Decodes a stored JSON string, returning null if malformed so a damaged
  /// record can never break loading a chat.
  static ReplyVersion? tryDecode(String source) {
    try {
      final decoded = jsonDecode(source);
      if (decoded is! Map) return null;
      final content = decoded['content'];
      final rawTimestamp = decoded['timestamp'];
      if (content is! String || rawTimestamp is! String) return null;
      final timestamp = DateTime.tryParse(rawTimestamp);
      if (timestamp == null) return null;

      final rawCitations = decoded['citations'];
      final List<String>? citations = rawCitations is List
          ? [
              for (final item in rawCitations)
                if (item is String && MessageCitation.tryDecode(item) != null)
                  item,
            ]
          : null;

      final rawToolCalls = decoded['toolCalls'];
      final List<String>? toolCalls = rawToolCalls is List
          ? [
              for (final item in rawToolCalls)
                if (item is String && ToolCallRecord.tryDecode(item) != null)
                  item,
            ]
          : null;

      return ReplyVersion(
        content: content,
        timestamp: timestamp,
        thinkingContent: decoded['thinkingContent'] is String
            ? decoded['thinkingContent'] as String
            : null,
        citations: citations,
        toolCalls: toolCalls,
        tokensPerSecond: decoded['tokensPerSecond'] is num
            ? (decoded['tokensPerSecond'] as num).toDouble()
            : null,
        modelId:
            decoded['modelId'] is String ? decoded['modelId'] as String : null,
        avatarSeed: decoded['avatarSeed'] is String
            ? decoded['avatarSeed'] as String
            : null,
        remoteUsage: decoded['remoteUsage'] is String &&
                RemoteUsage.tryDecode(decoded['remoteUsage'] as String) != null
            ? decoded['remoteUsage'] as String
            : null,
        fallback: ReplyFallback.tryDecode(decoded['fallback'])?.encode(),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ReplyVersion &&
        other.content == content &&
        other.thinkingContent == thinkingContent &&
        listEquals(other.citations, citations) &&
        listEquals(other.toolCalls, toolCalls) &&
        other.tokensPerSecond == tokensPerSecond &&
        other.timestamp == timestamp &&
        other.modelId == modelId &&
        other.avatarSeed == avatarSeed &&
        other.remoteUsage == remoteUsage &&
        other.fallback == fallback;
  }

  @override
  int get hashCode => Object.hash(
        content,
        thinkingContent,
        citations != null ? Object.hashAll(citations!) : null,
        toolCalls != null ? Object.hashAll(toolCalls!) : null,
        tokensPerSecond,
        timestamp,
        modelId,
        avatarSeed,
        remoteUsage,
        fallback,
      );
}
