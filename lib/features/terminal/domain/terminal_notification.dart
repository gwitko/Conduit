/// A notification a remote program asked the terminal to show, with the
/// iTerm2 `OSC 9` or the rxvt/Ghostty `OSC 777;notify` sequence. Coding
/// agents such as Codex and Claude Code use these to say a turn is done or
/// that they need input.
class TerminalNotification {
  const TerminalNotification({this.title, required this.body});

  final String? title;
  final String body;

  static const maxLength = 240;

  static final _digits = RegExp(r'^\d+$');
  static final _controls = RegExp(r'[\x00-\x1f\x7f]');

  static TerminalNotification? tryParseOsc(String code, List<String> args) {
    switch (code) {
      case '9':
        // `OSC 9;4;...` and other numeric forms are ConEmu progress and
        // control commands, not messages.
        if (args.isEmpty || _digits.hasMatch(args.first)) return null;
        final body = _clean(args.join(';'));
        return body.isEmpty ? null : TerminalNotification(body: body);
      case '777':
        if (args.length < 2 || args.first != 'notify') return null;
        final title = _clean(args[1]);
        final body = _clean(args.sublist(2).join(';'));
        if (title.isEmpty && body.isEmpty) return null;
        return body.isEmpty
            ? TerminalNotification(body: title)
            : TerminalNotification(
                title: title.isEmpty ? null : title,
                body: body,
              );
    }
    return null;
  }

  static String _clean(String text) {
    final cleaned = text.replaceAll(_controls, ' ').trim();
    return cleaned.length > maxLength
        ? '${cleaned.substring(0, maxLength - 1)}…'
        : cleaned;
  }
}
