import 'package:flutter/services.dart';

const _channel = MethodChannel('conduit/app_info');

/// Speech to text through the speech recognizer app the user installed
/// (#112). Conduit never records audio itself, so an offline recognizer
/// keeps dictation on the device.
abstract final class VoiceInput {
  /// Whether a speech recognizer is installed. False where the platform has
  /// no handler (iOS, where the keyboard's own dictation does this).
  static Future<bool> available() async {
    try {
      return await _channel.invokeMethod<bool>('voiceInputAvailable') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// What the user said, or null when they cancelled.
  static Future<String?> listen() async {
    try {
      final text = await _channel.invokeMethod<String>('voiceInput');
      return (text == null || text.trim().isEmpty) ? null : text.trim();
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
