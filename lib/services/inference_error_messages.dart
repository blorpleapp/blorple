import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' show ClientException;

import 'context_budget_manager.dart';
import 'generation_pipeline.dart' show AgentLoopLimitError;
import 'inference_service.dart';
import 'network_gateway.dart';

/// Turns an error from the inference pipeline into a message a person can act
/// on. Every message says what happened and what to try next; the raw
/// exception is kept out of sight unless nothing better is known.
/// [replyStarted]: words had arrived, so the server was reached.
String friendlyInferenceError(Object error, {bool replyStarted = false}) {
  if (error is ContextExhaustedError) {
    return error.truncatedToolCall
        ? 'The model ran out of context while writing a tool call.\n\n'
            'Tap "Raise context" to expand the context window and reload.'
        : 'The conversation reached this model\'s active context limit.\n\n'
            'Tap "Raise context" to expand the window and reload, or start a new chat.';
  }
  if (error is AgentLoopLimitError) {
    return 'The model kept using tools without writing an answer.\n\n'
        'Ask for one thing at a time, or pick a larger model.';
  }
  if (error is ContextWindowError) {
    return 'That prompt or conversation exceeds this model\'s context limit.\n\n'
        'Start a new chat, shorten attached text, or pick a model with a '
        'larger context window.';
  }
  if (error is InsufficientMemoryError) {
    return 'This device ran out of memory loading the model.\n\n'
        'Switch to a smaller model matched to your device RAM, close other '
        'apps, or lower the context length in chat settings.';
  }
  if (error is ModelCorruptedError) {
    return 'This model file looks damaged or incomplete.\n\n'
        'Delete it in Model Store and download it again.';
  }
  if (error is ModelFormatUnsupportedError) {
    return error.message;
  }
  if (error is InferenceException) {
    final lower = error.message.toLowerCase();
    if (lower.contains('not installed')) {
      return 'That model is not installed on this device.\n\n'
          'Open Model Store to download it, or pick another model.';
    }
    if (lower.contains('already generating')) {
      return 'The model is still busy with the previous reply.\n\n'
          'Wait a moment or tap stop, then try again.';
    }
    return error.message;
  }
  if (error is StrictOfflineError) {
    return 'Strict Offline Mode is on, so nothing was sent.\n\n'
        'Pick a model on this phone, or turn it off in '
        'Settings > Privacy & Network Centre.';
  }
  if (error is NetworkPolicyError) return error.message;
  if (error is SocketException ||
      error is ClientException ||
      error is TimeoutException) {
    if (replyStarted) {
      return 'The connection broke off before the reply was finished.\n\n'
          'Tap Regenerate to try again, and keep the app open if the reply '
          'takes long.';
    }
    return 'Could not reach the model server.\n\n'
        'Check your connection and that the server (for example Ollama) is '
        'running, then try again.';
  }
  return 'Something went wrong while generating a reply.\n\n'
      'You can try again. Details: $error';
}
