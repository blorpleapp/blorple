import '../core/constants/app_constants.dart';
import 'storage_service.dart';

/// Named Jinja chat template overrides for GGUF models loaded via llama.cpp.
///
/// Only [fromFile] uses the GGUF's embedded `tokenizer.chat_template`. Every
/// other option supplies a complete Jinja template to `ModelParams.chatTemplate`.
enum ChatTemplatePreset {
  fromFile(id: 'default', label: 'From the file'),
  chatml(id: 'chatml', label: 'ChatML'),
  llama3(id: 'llama3', label: 'Llama 3'),
  mistral(id: 'mistral', label: 'Mistral'),
  gemma(id: 'gemma', label: 'Gemma'),
  phi(id: 'phi', label: 'Phi'),
  alpaca(id: 'alpaca', label: 'Alpaca'),
  plain(id: 'plain', label: 'Plain completion');

  const ChatTemplatePreset({
    required this.id,
    required this.label,
  });

  /// Short stable identifier stored in model settings and diagnostics.
  final String id;

  /// English fallback display label (UI localizes via `AppLocalizations`).
  final String label;

  /// True when overriding the GGUF's built-in template.
  bool get isOverride => this != ChatTemplatePreset.fromFile;

  /// Plain completion and Alpaca have no native tool-call framing, so native
  /// tool schemas must be disabled while they are active.
  bool get disablesNativeTools =>
      this == ChatTemplatePreset.plain || this == ChatTemplatePreset.alpaca;

  /// Jinja source passed to `ModelParams.chatTemplate`, or `null` for the
  /// model file's own template.
  String? get jinjaTemplate => switch (this) {
        ChatTemplatePreset.fromFile => null,
        ChatTemplatePreset.chatml => chatMlJinjaTemplate,
        ChatTemplatePreset.llama3 => llama3JinjaTemplate,
        ChatTemplatePreset.mistral => mistralJinjaTemplate,
        ChatTemplatePreset.gemma => gemmaJinjaTemplate,
        ChatTemplatePreset.phi => phiJinjaTemplate,
        ChatTemplatePreset.alpaca => alpacaJinjaTemplate,
        ChatTemplatePreset.plain => plainCompletionJinjaTemplate,
      };

  static const Set<String> allowedDiagnosticIds = {
    'default',
    'chatml',
    'llama3',
    'mistral',
    'gemma',
    'phi',
    'alpaca',
    'plain',
  };

  static ChatTemplatePreset fromId(Object? raw) {
    if (raw is String) {
      final normalized = raw.trim().toLowerCase();
      for (final preset in values) {
        if (preset.id == normalized) return preset;
      }
    }
    return ChatTemplatePreset.fromFile;
  }

  /// Reads the saved chat template override for [modelId] from model settings.
  static ChatTemplatePreset readForModel(
    StorageService storage,
    String modelId,
  ) {
    final raw =
        storage.getSetting('${AppConstants.modelSettingsPrefixKey}$modelId');
    if (raw is Map) {
      return fromId(raw['chatTemplate']);
    }
    return ChatTemplatePreset.fromFile;
  }
}

/// ChatML (`<|im_start|>` / `<|im_end|>`) template with native system role.
const String chatMlJinjaTemplate = "{%- for message in messages %}"
    "{{- '<|im_start|>' + message['role'] + '\\n' + message['content'] + '<|im_end|>\\n' }}"
    "{%- endfor %}"
    "{%- if add_generation_prompt %}"
    "{{- '<|im_start|>assistant\\n' }}"
    "{%- endif %}";

/// Llama 3 Instruct template (`<|begin_of_text|>`, header tokens, `<|eot_id|>`).
const String llama3JinjaTemplate = "{{- '<|begin_of_text|>' }}"
    "{%- for message in messages %}"
    "{{- '<|start_header_id|>' + message['role'] + '<|end_header_id|>\\n\\n' + message['content'] | trim + '<|eot_id|>' }}"
    "{%- endfor %}"
    "{%- if add_generation_prompt %}"
    "{{- '<|start_header_id|>assistant<|end_header_id|>\\n\\n' }}"
    "{%- endif %}";

/// Mistral Instruct template (`<s>[INST] ... [/INST]...</s>`), folding any
/// leading system prompt into the first user instruction.
const String mistralJinjaTemplate =
    "{{- bos_token if bos_token is defined else '<s>' }}"
    "{%- set ns = namespace(system='') %}"
    "{%- for message in messages %}"
    "{%- if message['role'] == 'system' %}"
    "{%- set ns.system = ns.system + message['content'] | trim + '\\n\\n' %}"
    "{%- elif message['role'] == 'user' %}"
    "{{- '[INST] ' + ns.system + message['content'] | trim + ' [/INST]' }}"
    "{%- set ns.system = '' %}"
    "{%- elif message['role'] == 'assistant' %}"
    "{{- ' ' + message['content'] | trim + (eos_token if eos_token is defined else '</s>') }}"
    "{%- endif %}"
    "{%- endfor %}"
    "{%- if ns.system != '' %}"
    "{{- '[INST] ' + ns.system | trim + ' [/INST]' }}"
    "{%- endif %}"
    "{%- if add_generation_prompt and (messages | length == 0 or messages[-1]['role'] == 'assistant') %}"
    "{{- '[INST] [/INST]' }}"
    "{%- endif %}";

/// Gemma Instruct template (`<bos><start_of_turn>user/model...<end_of_turn>`),
/// prepending any system prompt to the first user turn.
const String gemmaJinjaTemplate =
    "{{- bos_token if bos_token is defined else '<bos>' }}"
    "{%- set ns = namespace(system='') %}"
    "{%- for message in messages %}"
    "{%- if message['role'] == 'system' %}"
    "{%- set ns.system = ns.system + message['content'] | trim + '\\n\\n' %}"
    "{%- elif message['role'] == 'user' %}"
    "{{- '<start_of_turn>user\\n' + ns.system + message['content'] | trim + '<end_of_turn>\\n' }}"
    "{%- set ns.system = '' %}"
    "{%- elif message['role'] == 'assistant' %}"
    "{{- '<start_of_turn>model\\n' + message['content'] | trim + '<end_of_turn>\\n' }}"
    "{%- endif %}"
    "{%- endfor %}"
    "{%- if ns.system != '' %}"
    "{{- '<start_of_turn>user\\n' + ns.system | trim + '<end_of_turn>\\n' }}"
    "{%- endif %}"
    "{%- if add_generation_prompt %}"
    "{{- '<start_of_turn>model\\n' }}"
    "{%- endif %}";

/// Phi-3 / Phi-4 Instruct template (`<|system|>`, `<|user|>`, `<|assistant|>`, `<|end|>`).
const String phiJinjaTemplate = "{%- for message in messages %}"
    "{{- '<|' + message['role'] + '|>\\n' + message['content'] | trim + '<|end|>\\n' }}"
    "{%- endfor %}"
    "{%- if add_generation_prompt %}"
    "{{- '<|assistant|>\\n' }}"
    "{%- endif %}";

/// Alpaca instruction/response template.
const String alpacaJinjaTemplate = "{%- for message in messages %}"
    "{%- if message['role'] == 'system' %}"
    "{{- message['content'] | trim + '\\n\\n' }}"
    "{%- elif message['role'] == 'user' %}"
    "{{- '### Instruction:\\n' + message['content'] | trim + '\\n\\n' }}"
    "{%- elif message['role'] == 'assistant' %}"
    "{{- '### Response:\\n' + message['content'] | trim + '\\n\\n' }}"
    "{%- endif %}"
    "{%- endfor %}"
    "{%- if add_generation_prompt %}"
    "{{- '### Response:\\n' }}"
    "{%- endif %}";

/// Plain completion: joins message text directly without any role markers.
const String plainCompletionJinjaTemplate = "{%- for message in messages %}"
    "{{- message['content'] }}"
    "{%- if not loop.last %}{{- '\\n\\n' }}{%- endif %}"
    "{%- endfor %}"
    "{%- if add_generation_prompt and (messages | length > 0) %}"
    "{{- '\\n' }}"
    "{%- endif %}";
