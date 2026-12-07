import 'package:conduit_vt/conduit_vt.dart';
import 'package:flutter/foundation.dart';

class TerminalKeyboardController extends TerminalInputHandler
    with ChangeNotifier {
  TerminalKeyboardController(this._delegate);

  final TerminalInputHandler _delegate;

  bool _ctrl = false;
  bool _alt = false;

  bool get ctrl => _ctrl;
  bool get alt => _alt;

  set ctrl(bool value) {
    if (_ctrl == value) {
      return;
    }
    _ctrl = value;
    notifyListeners();
  }

  set alt(bool value) {
    if (_alt == value) {
      return;
    }
    _alt = value;
    notifyListeners();
  }

  void clearModifiers() {
    if (!_ctrl && !_alt) {
      return;
    }
    _ctrl = false;
    _alt = false;
    notifyListeners();
  }

  @override
  String? call(TerminalKeyboardEvent event) {
    final usesToggledModifier = _ctrl || _alt;
    final modified = event.copyWith(
      ctrl: event.ctrl || _ctrl,
      alt: event.alt || _alt,
    );
    final result = modifiedCursorKey(modified) ?? _delegate.call(modified);
    if (usesToggledModifier) {
      clearModifiers();
    }
    return result;
  }
}

/// The xterm sequence for an arrow, Home or End key pressed with Ctrl or Alt,
/// such as `ESC [1;3A` for Alt+Up, or null for any other event.
///
/// conduit_vt's keytab sends the Ctrl code (`;5`) for every modified cursor
/// key, so Alt+Arrow could not be told apart from Ctrl+Arrow.
@visibleForTesting
String? modifiedCursorKey(TerminalKeyboardEvent event) {
  if (!event.ctrl && !event.alt) return null;
  final suffix = switch (event.key) {
    TerminalKey.arrowUp => 'A',
    TerminalKey.arrowDown => 'B',
    TerminalKey.arrowRight => 'C',
    TerminalKey.arrowLeft => 'D',
    TerminalKey.home => 'H',
    TerminalKey.end => 'F',
    _ => null,
  };
  if (suffix == null) return null;
  final modifier =
      1 + (event.shift ? 1 : 0) + (event.alt ? 2 : 0) + (event.ctrl ? 4 : 0);
  return '\x1b[1;$modifier$suffix';
}
