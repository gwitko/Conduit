import 'package:conduit/features/terminal/domain/terminal_notification.dart';
import 'package:conduit/features/terminal/domain/terminal_string_sequence_filter.dart';
import 'package:conduit_vt/conduit_vt.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const esc = '\x1b';

  group('TerminalNotification.tryParseOsc', () {
    test('reads an iTerm2 OSC 9 message', () {
      final n = TerminalNotification.tryParseOsc('9', ['Agent turn complete']);
      expect(n?.title, isNull);
      expect(n?.body, 'Agent turn complete');
    });

    test('keeps semicolons inside an OSC 9 message', () {
      final n = TerminalNotification.tryParseOsc('9', ['Done', ' 3 files']);
      expect(n?.body, 'Done; 3 files');
    });

    test('ignores ConEmu progress and other numeric OSC 9 commands', () {
      expect(TerminalNotification.tryParseOsc('9', ['4', '1', '50']), isNull);
      expect(TerminalNotification.tryParseOsc('9', ['1']), isNull);
    });

    test('ignores an empty message', () {
      expect(TerminalNotification.tryParseOsc('9', ['  ']), isNull);
      expect(TerminalNotification.tryParseOsc('9', []), isNull);
    });

    test('reads OSC 777 notify with a title and body', () {
      final n = TerminalNotification.tryParseOsc('777', [
        'notify',
        'Claude Code',
        'Needs your permission',
      ]);
      expect(n?.title, 'Claude Code');
      expect(n?.body, 'Needs your permission');
    });

    test('uses an OSC 777 title alone as the body', () {
      final n = TerminalNotification.tryParseOsc('777', ['notify', 'Done']);
      expect(n?.title, isNull);
      expect(n?.body, 'Done');
    });

    test('ignores other OSC 777 commands and unrelated codes', () {
      expect(TerminalNotification.tryParseOsc('777', ['preexec']), isNull);
      expect(TerminalNotification.tryParseOsc('1337', ['File=x']), isNull);
    });

    test('drops control characters and caps the length', () {
      final n = TerminalNotification.tryParseOsc('9', ['a\tb${'x' * 400}']);
      expect(n!.body.startsWith('a b'), isTrue);
      expect(n.body.length, TerminalNotification.maxLength);
    });
  });

  group('tmux passthrough', () {
    test('unwraps an OSC 9 that tmux passed through', () {
      final filter = TerminalStringSequenceFilter();
      final out = filter.process(
        'a${esc}Ptmux;$esc$esc]9;Turn done\x07$esc\\b',
      );
      expect(out, 'a$esc]9;Turn done\x07b');
    });

    test('unwraps an ST-terminated sequence inside the passthrough', () {
      final filter = TerminalStringSequenceFilter();
      final out = filter.process('${esc}Ptmux;$esc$esc]9;hi$esc$esc\\$esc\\');
      expect(out, '$esc]9;hi$esc\\');
    });

    test('works when the passthrough is split across chunks', () {
      final filter = TerminalStringSequenceFilter();
      const input = 'x${esc}Ptmux;$esc$esc]9;split\x07$esc\\y';
      final out = StringBuffer();
      for (final char in input.split('')) {
        out.write(filter.process(char));
      }
      expect(out.toString(), 'x$esc]9;split\x07y');
    });

    test('still strips other DCS sequences, even inside the passthrough', () {
      final filter = TerminalStringSequenceFilter();
      expect(filter.process('a${esc}Ptmu$esc\\b'), 'ab');
      expect(filter.process('a${esc}P+q4D73$esc\\b'), 'ab');
      expect(
        filter.process('a${esc}Ptmux;$esc${esc}P+q4D73$esc$esc\\$esc\\b'),
        'ab',
      );
    });

    test('reaches the terminal as a private OSC', () {
      final filter = TerminalStringSequenceFilter();
      final terminal = Terminal();
      TerminalNotification? seen;
      terminal.onPrivateOSC = (code, args) {
        seen = TerminalNotification.tryParseOsc(code, args);
      };
      terminal.write(
        filter.process('${esc}Ptmux;$esc$esc]777;notify;Codex;Ready\x07$esc\\'),
      );
      expect(seen?.title, 'Codex');
      expect(seen?.body, 'Ready');
    });
  });
}
