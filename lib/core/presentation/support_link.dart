import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The Ko-fi page, offered only in builds that may link to outside payments.
class SupportLink {
  const SupportLink._();

  static const url = 'https://ko-fi.com/gwitko';
  static const _channel = MethodChannel('conduit/app_info');

  /// True on the F-Droid / GitHub build. Google Play and the App Store do
  /// not allow linking to outside tips, so those builds never show it.
  static Future<bool> available() async {
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      return await _channel.invokeMethod<bool>('supportLinks') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static Future<void> open() async {
    try {
      await _channel.invokeMethod<bool>('openUrl', url);
    } on MissingPluginException {
      // Nothing to open with.
    } on PlatformException {
      // No browser installed.
    }
  }
}
