import 'dart:convert';

const _namedKeys = <String, int>{
  'space': 0x20,
  'escape': 0x1b,
  'tab': 0x09,
  'enter': 0x0d,
  'bspace': 0x7f,
};

/// The bytes a terminal sends for a key written as in tmux.conf, such as
/// `C-a`, `^a`, `C-Space`, `M-a`, `C-M-x` or a single character like `` ` ``.
/// Null when the key has no plain terminal encoding.
List<int>? tmuxKeyBytes(String spec) {
  var rest = spec.trim();
  var ctrl = false;
  var meta = false;
  while (true) {
    final head = rest.length > 2 ? rest.substring(0, 2).toUpperCase() : '';
    if (head == 'C-') {
      ctrl = true;
      rest = rest.substring(2);
    } else if (head == 'M-') {
      meta = true;
      rest = rest.substring(2);
    } else if (rest.length == 2 && rest.startsWith('^')) {
      ctrl = true;
      rest = rest.substring(1);
    } else {
      break;
    }
  }
  if (rest.isEmpty) return null;

  final named = _namedKeys[rest.toLowerCase()];
  var key = named != null
      ? [named]
      : rest.runes.length == 1
      ? utf8.encode(rest)
      : null;
  if (key == null) return null;

  if (ctrl) {
    if (key.length != 1) return null;
    final c = key.single;
    final controlled = switch (c) {
      0x20 || 0x40 => 0x00, // Space, @
      0x3f => 0x7f, // ?
      0x2f => 0x1f, // /
      >= 0x61 && <= 0x7a => c - 0x60, // a-z
      >= 0x41 && <= 0x5f => c - 0x40, // A-Z [ \ ] ^ _
      _ => null,
    };
    if (controlled == null) return null;
    key = [controlled];
  }
  return meta ? [0x1b, ...key] : key;
}
