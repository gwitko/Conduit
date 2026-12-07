import 'dart:typed_data';

import 'package:conduit_vt/conduit_vt.dart';
import 'package:flutter/painting.dart';

/// Encodes the visible terminal screen with resolved colours for the Android
/// home-screen widget, which draws it natively.
///
/// Each row becomes a list of runs: `t` holds the run texts and `s` four ints
/// per run (start column, foreground ARGB, background ARGB or 0 for the
/// terminal background, attributes). Colours follow the same rules as
/// conduit_vt's painter, so the widget matches the in-app terminal.
class TerminalWidgetScreen {
  TerminalWidgetScreen(this.theme) : _palette = _buildPalette(theme);

  /// Attribute bit for a run that holds one double-width character.
  static const wideFlag = 1 << 16;

  final TerminalTheme theme;
  final List<int> _palette;

  List<Map<String, Object>> encode(Terminal terminal) {
    final buffer = terminal.buffer;
    final start = (buffer.height - terminal.viewHeight).clamp(0, buffer.height);
    final rows = <Map<String, Object>>[];
    for (var i = start; i < buffer.height; i++) {
      rows.add(_encodeLine(buffer.lines[i], terminal.viewWidth));
    }
    while (rows.isNotEmpty && (rows.last['t']! as List).isEmpty) {
      rows.removeLast();
    }
    return rows;
  }

  Map<String, Object> _encodeLine(BufferLine line, int columns) {
    final length = line.length < columns ? line.length : columns;
    var end = length;
    while (end > 0 && _isBlank(line, end - 1)) {
      end--;
    }

    final texts = <String>[];
    final styles = <int>[];
    final text = StringBuffer();
    var runStart = 0;
    int? runFg;
    int? runBg;
    int? runAttrs;

    void flush() {
      if (text.isEmpty) return;
      texts.add(text.toString());
      styles.addAll([runStart, runFg!, runBg!, runAttrs!]);
      text.clear();
    }

    for (var col = 0; col < end; col++) {
      // The cell after a double-width character is its right half.
      if (col > 0 && line.getWidth(col - 1) == 2) continue;

      final codePoint = line.getCodePoint(col);
      final wide = line.getWidth(col) == 2;
      final attrs = line.getAttributes(col);
      var fg = _resolve(line.getForeground(col), theme.foreground);
      var bg = _resolveBackground(line.getBackground(col));
      if (attrs & CellAttr.inverse != 0) {
        final swappedBg = fg;
        fg = bg == 0 ? _argb(theme.background) : bg;
        bg = swappedBg;
      }
      final runAttributes = attrs | (wide ? wideFlag : 0);

      final sameStyle =
          fg == runFg && bg == runBg && runAttributes == runAttrs && !wide;
      if (!sameStyle || (runAttrs ?? 0) & wideFlag != 0) {
        flush();
        runStart = col;
        runFg = fg;
        runBg = bg;
        runAttrs = runAttributes;
      }
      text.write(codePoint == 0 ? ' ' : String.fromCharCode(codePoint));
    }
    flush();
    return {'t': texts, 's': Int32List.fromList(styles)};
  }

  bool _isBlank(BufferLine line, int col) {
    final codePoint = line.getCodePoint(col);
    if (codePoint != 0 && codePoint != 0x20) return false;
    if (line.getAttributes(col) & CellAttr.inverse != 0) return false;
    return line.getBackground(col) & CellColor.typeMask == CellColor.normal;
  }

  int _resolve(int cellColor, Color fallback) {
    final type = cellColor & CellColor.typeMask;
    final value = cellColor & CellColor.valueMask;
    switch (type) {
      case CellColor.normal:
        return _argb(fallback);
      case CellColor.named:
      case CellColor.palette:
        return _palette[value.clamp(0, 255)];
      default:
        return value | 0xFF000000;
    }
  }

  int _resolveBackground(int cellColor) {
    if (cellColor & CellColor.typeMask == CellColor.normal) return 0;
    return _resolve(cellColor, theme.background);
  }

  static int _argb(Color color) => color.toARGB32();

  /// The xterm 256-colour palette on top of the theme's 16 colours.
  static List<int> _buildPalette(TerminalTheme theme) {
    final named = [
      theme.black,
      theme.red,
      theme.green,
      theme.yellow,
      theme.blue,
      theme.magenta,
      theme.cyan,
      theme.white,
      theme.brightBlack,
      theme.brightRed,
      theme.brightGreen,
      theme.brightYellow,
      theme.brightBlue,
      theme.brightMagenta,
      theme.brightCyan,
      theme.brightWhite,
    ].map(_argb);
    const levels = [0, 95, 135, 175, 215, 255];
    return [
      ...named,
      for (var i = 0; i < 216; i++)
        0xFF000000 |
            levels[i ~/ 36] << 16 |
            levels[(i ~/ 6) % 6] << 8 |
            levels[i % 6],
      for (var i = 0; i < 24; i++)
        0xFF000000 | (8 + i * 10) << 16 | (8 + i * 10) << 8 | (8 + i * 10),
    ];
  }
}
