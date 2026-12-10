import 'dart:async';
import 'dart:ui' show FlutterView;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Brings the on-screen keyboard back after the user switches to another app
/// and returns.
///
/// Android hides the keyboard when the app goes to the background and does
/// not ask for it again on return, which leaves the focused field (the
/// terminal or the compose bar) without a keyboard, on some devices with a
/// blank band where it belongs. This notes whether the keyboard was up and
/// which field had focus when the app lost the foreground, and on return
/// refocuses that field and shows the keyboard. A keyboard the user had
/// hidden stays hidden.
class KeyboardResumeRestorer with WidgetsBindingObserver {
  KeyboardResumeRestorer({required this.view}) {
    WidgetsBinding.instance.addObserver(this);
    _lifecycle = AppLifecycleListener(
      onInactive: _noteKeyboardOnLeave,
      onResume: _restoreKeyboardOnReturn,
    );
  }

  /// The window whose keyboard inset is read: a Scaffold strips the inset
  /// from its body's MediaQuery.
  final FlutterView Function() view;

  late final AppLifecycleListener _lifecycle;
  bool _disposed = false;

  /// The field that had focus with the keyboard up when the app last lost
  /// the foreground; null if the keyboard was down.
  FocusNode? _focusWhenLeft;

  /// Set when the keyboard is asked for on return, cleared once it has
  /// risen. Leaving again before then still counts as up.
  bool _keyboardRequested = false;

  bool get _keyboardShowing => view().viewInsets.bottom > 0;

  @override
  void didChangeMetrics() {
    if (_keyboardRequested && _keyboardShowing) _keyboardRequested = false;
  }

  void _noteKeyboardOnLeave() {
    final keyboardUp = _keyboardRequested || _keyboardShowing;
    _focusWhenLeft = keyboardUp ? FocusManager.instance.primaryFocus : null;
  }

  void _restoreKeyboardOnReturn() {
    final focus = _focusWhenLeft;
    _focusWhenLeft = null;
    if (focus == null) return;
    _keyboardRequested = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final fieldMounted = focus.context?.mounted ?? false;
      if (_disposed || !fieldMounted || !focus.canRequestFocus) return;
      focus.requestFocus();
      unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.show'));
    });
  }

  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _lifecycle.dispose();
  }
}
