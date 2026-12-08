import 'dart:convert';
import 'dart:typed_data';

/// An image a program sent with the iTerm2 inline image escape sequence,
/// `ESC ] 1337 ; File=[args] : <base64> BEL`, as `imgcat` does.
///
/// Conduit shows these in a viewer over the terminal instead of drawing them
/// into the grid.
class TerminalInlineImage {
  const TerminalInlineImage({required this.bytes, this.name});

  /// Images larger than this are ignored.
  static const maxBytes = 32 * 1024 * 1024;

  final Uint8List bytes;

  /// File name from the `name=` argument, if one was sent.
  final String? name;

  /// Parses the private OSC [code] with its `;`-separated [args], as
  /// conduit_vt reports them. Returns null for anything that is not an inline
  /// image, or that is malformed.
  static TerminalInlineImage? tryParseOsc(String code, List<String> args) {
    if (code != '1337' || args.isEmpty) return null;
    final body = args.join(';');
    if (!body.startsWith('File=')) return null;
    final colon = body.indexOf(':');
    if (colon < 0) return null;

    final params = <String, String>{};
    for (final part in body.substring(5, colon).split(';')) {
      final eq = part.indexOf('=');
      if (eq > 0) params[part.substring(0, eq)] = part.substring(eq + 1);
    }
    // Without inline=1, iTerm2 downloads the file instead of showing it.
    if (params['inline'] != '1') return null;

    final data = body.substring(colon + 1).replaceAll(RegExp(r'\s'), '');
    if (data.isEmpty || data.length > maxBytes * 4 ~/ 3 + 4) return null;
    final Uint8List bytes;
    try {
      bytes = base64.decode(base64.normalize(data));
    } on FormatException {
      return null;
    }

    return TerminalInlineImage(bytes: bytes, name: _decodeName(params['name']));
  }

  static String? _decodeName(String? encoded) {
    if (encoded == null || encoded.isEmpty) return null;
    try {
      final name = utf8.decode(base64.decode(base64.normalize(encoded)));
      return name.trim().isEmpty ? null : name.trim();
    } on FormatException {
      return null;
    }
  }
}
