class TerminalStringSequenceFilter {
  static const Set<int> _introducers = {0x50, 0x58, 0x5e, 0x5f};
  static const int _dcs = 0x50;
  static const int _esc = 0x1b;
  static const int _st8bit = 0x9c;
  static const int _stFinal = 0x5c;
  static const String _tmuxPrefix = 'tmux;';

  _FilterState _state = _FilterState.normal;
  final _prefix = StringBuffer();

  /// Filters what tmux passes through from the program inside it, such as
  /// an agent's `OSC 9` notification (`allow-passthrough on`).
  TerminalStringSequenceFilter? _inner;

  void reset() {
    _state = _FilterState.normal;
    _prefix.clear();
    _inner?.reset();
  }

  String process(String chunk) {
    final out = StringBuffer();
    for (final code in chunk.codeUnits) {
      switch (_state) {
        case _FilterState.normal:
          if (code == _esc) {
            _state = _FilterState.sawEsc;
          } else {
            out.writeCharCode(code);
          }
        case _FilterState.sawEsc:
          if (code == _dcs) {
            _prefix.clear();
            _state = _FilterState.dcsPrefix;
          } else if (_introducers.contains(code)) {
            _state = _FilterState.stripping;
          } else {
            out.writeCharCode(_esc);
            if (code == _esc) {
              _state = _FilterState.sawEsc;
            } else {
              out.writeCharCode(code);
              _state = _FilterState.normal;
            }
          }
        case _FilterState.dcsPrefix:
          if (code == _esc) {
            _state = _FilterState.strippingSawEsc;
          } else if (code == _st8bit) {
            _state = _FilterState.normal;
          } else {
            _prefix.writeCharCode(code);
            final prefix = _prefix.toString();
            if (prefix == _tmuxPrefix) {
              (_inner ??= TerminalStringSequenceFilter()).reset();
              _state = _FilterState.passthrough;
            } else if (!_tmuxPrefix.startsWith(prefix)) {
              _state = _FilterState.stripping;
            }
          }
        case _FilterState.passthrough:
          if (code == _esc) {
            _state = _FilterState.passthroughSawEsc;
          } else if (code == _st8bit) {
            _state = _FilterState.normal;
          } else {
            out.write(_inner!.process(String.fromCharCode(code)));
          }
        case _FilterState.passthroughSawEsc:
          if (code == _esc) {
            // tmux doubles every escape inside the passthrough.
            out.write(_inner!.process('\x1b'));
            _state = _FilterState.passthrough;
          } else if (code == _stFinal) {
            _state = _FilterState.normal;
          } else {
            out.write(_inner!.process(String.fromCharCodes([_esc, code])));
            _state = _FilterState.passthrough;
          }
        case _FilterState.stripping:
          if (code == _esc) {
            _state = _FilterState.strippingSawEsc;
          } else if (code == _st8bit) {
            _state = _FilterState.normal;
          }
        case _FilterState.strippingSawEsc:
          if (code == _stFinal) {
            _state = _FilterState.normal;
          } else if (code != _esc) {
            _state = _FilterState.stripping;
          }
      }
    }
    return out.toString();
  }
}

enum _FilterState {
  normal,
  sawEsc,
  dcsPrefix,
  passthrough,
  passthroughSawEsc,
  stripping,
  strippingSawEsc,
}
