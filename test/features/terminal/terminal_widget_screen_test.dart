import 'package:conduit/core/theme/app_palette.dart';
import 'package:conduit/features/terminal/presentation/terminal_widget_screen.dart';
import 'package:conduit_vt/conduit_vt.dart';
import 'package:flutter/material.dart' show Brightness;
import 'package:flutter_test/flutter_test.dart';

void main() {
  final theme = AppPalette.values.first.terminalThemeFor(Brightness.dark);
  final screen = TerminalWidgetScreen(theme);

  Terminal terminalWith(String output) =>
      Terminal(maxLines: 100)
        ..resize(30, 4)
        ..write(output);

  test('splits a row into coloured runs', () {
    final rows = screen.encode(terminalWith('\x1b[31mred\x1b[0m plain'));
    expect(rows, hasLength(1));
    expect(rows.first['t'], ['red', ' plain']);
    final styles = rows.first['s']! as List<int>;
    expect(styles[0], 0);
    expect(styles[1].toUnsigned(32), theme.red.toARGB32());
    expect(styles[2], 0);
    expect(styles[4], 3);
    expect(styles[5].toUnsigned(32), theme.foreground.toARGB32());
  });

  test('inverse swaps colours and background is kept', () {
    final rows = screen.encode(terminalWith('\x1b[7mx\x1b[0m'));
    final styles = rows.first['s']! as List<int>;
    expect(styles[1].toUnsigned(32), theme.background.toARGB32());
    expect(styles[2].toUnsigned(32), theme.foreground.toARGB32());
  });

  test('a wide character gets its own flagged run', () {
    final rows = screen.encode(terminalWith('a界b'));
    expect(rows.first['t'], ['a', '界', 'b']);
    final styles = rows.first['s']! as List<int>;
    expect(styles[4 + 3] & TerminalWidgetScreen.wideFlag, isNonZero);
    expect(styles[8], 3);
  });

  test('drops trailing blank rows', () {
    expect(screen.encode(terminalWith('one\r\n\r\n')), hasLength(1));
  });
}
