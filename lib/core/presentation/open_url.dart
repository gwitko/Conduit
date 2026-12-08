import 'package:flutter/services.dart';

const _channel = MethodChannel('conduit/app_info');

/// Opens the https [url] in the browser where the platform supports it,
/// otherwise copies it. Returns true when it was opened.
Future<bool> openOrCopyUrl(String url) async {
  try {
    final opened = await _channel.invokeMethod<bool>('openUrl', url);
    if (opened ?? false) return true;
  } on MissingPluginException {
    // No native handler (iOS): copy instead.
  } on PlatformException {
    // No browser installed: copy instead.
  }
  await Clipboard.setData(ClipboardData(text: url));
  return false;
}
