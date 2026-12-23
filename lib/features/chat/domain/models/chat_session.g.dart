// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_session.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ChatSessionAdapter extends TypeAdapter<ChatSession> {
  @override
  final typeId = 1;

  @override
  ChatSession read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    final rawLorebookOverrides = fields[17];
    Map<String, bool>? lorebookOverrides;
    if (rawLorebookOverrides is Map) {
      lorebookOverrides = {
        for (final entry in rawLorebookOverrides.entries)
          if (entry.key is String && entry.value is bool)
            entry.key as String: entry.value as bool,
      };
    }
    return ChatSession(
      id: fields[0] as String,
      title: fields[1] as String,
      model: fields[2] as String,
      messages: (fields[3] as List).cast<ChatMessage>(),
      createdAt: fields[4] as DateTime,
      systemPrompt: fields[5] as String?,
      temperature: (fields[6] as num?)?.toDouble(),
      topP: (fields[7] as num?)?.toDouble(),
      topK: (fields[8] as num?)?.toInt(),
      systemPromptId: fields[9] as String?,
      projectId: fields[10] as String?,
      minP: (fields[11] as num?)?.toDouble(),
      repeatPenalty: (fields[12] as num?)?.toDouble(),
      presencePenalty: (fields[13] as num?)?.toDouble(),
      frequencyPenalty: (fields[14] as num?)?.toDouble(),
      seed: (fields[15] as num?)?.toInt(),
      maxTokens: (fields[16] as num?)?.toInt(),
      lorebookOverrides: lorebookOverrides,
      useRag: fields[18] as bool?,
      useTools: fields[19] as bool?,
    );
  }

  @override
  void write(BinaryWriter writer, ChatSession obj) {
    writer
      ..writeByte(20)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.model)
      ..writeByte(3)
      ..write(obj.messages)
      ..writeByte(4)
      ..write(obj.createdAt)
      ..writeByte(5)
      ..write(obj.systemPrompt)
      ..writeByte(6)
      ..write(obj.temperature)
      ..writeByte(7)
      ..write(obj.topP)
      ..writeByte(8)
      ..write(obj.topK)
      ..writeByte(9)
      ..write(obj.systemPromptId)
      ..writeByte(10)
      ..write(obj.projectId)
      ..writeByte(11)
      ..write(obj.minP)
      ..writeByte(12)
      ..write(obj.repeatPenalty)
      ..writeByte(13)
      ..write(obj.presencePenalty)
      ..writeByte(14)
      ..write(obj.frequencyPenalty)
      ..writeByte(15)
      ..write(obj.seed)
      ..writeByte(16)
      ..write(obj.maxTokens)
      ..writeByte(17)
      ..write(obj.lorebookOverrides)
      ..writeByte(18)
      ..write(obj.useRag)
      ..writeByte(19)
      ..write(obj.useTools);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatSessionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
