import 'package:conduit/features/hosts/domain/ssh_target.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Receives `ssh://` links that another app handed to Conduit.
///
/// Links that arrive before the UI is ready (a cold start while the app lock is
/// up, for example) are queued and stay queued until [takePending] collects
/// them, so unlocking never loses a link.
class SshLinkController extends ChangeNotifier {
  SshLinkController([this._channel = const MethodChannel(channelName)]);

  static const String channelName = 'conduit/ssh_link';

  final MethodChannel _channel;
  final List<SshTarget> _pending = [];
  bool _started = false;

  bool get hasPending => _pending.isNotEmpty;

  /// Removes and returns the oldest queued target.
  SshTarget? takePending() {
    if (_pending.isEmpty) {
      return null;
    }
    return _pending.removeAt(0);
  }

  /// Registers for live links and collects any that arrived while Conduit was
  /// starting. Safe to call more than once.
  Future<void> start() async {
    if (_started) {
      return;
    }
    _started = true;
    _channel.setMethodCallHandler(_handleCall);
    try {
      final links =
          await _channel.invokeListMethod<String>('takePendingLinks') ??
          const <String>[];
      links.forEach(_enqueue);
    } on MissingPluginException {
      // Not running on a platform that delivers links.
    } on PlatformException {
      // A failed hand-off must not stop the app from starting.
    }
  }

  Future<Object?> _handleCall(MethodCall call) async {
    if (call.method == 'link' && call.arguments is String) {
      _enqueue(call.arguments as String);
    }
    return null;
  }

  void _enqueue(String link) {
    final target = SshTarget.tryParse(link);
    if (target == null) {
      return;
    }
    _pending.add(target);
    notifyListeners();
  }
}
