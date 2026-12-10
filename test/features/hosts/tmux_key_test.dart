import 'dart:convert';

import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/domain/tmux_key.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_doubles.dart';

void main() {
  group('tmuxKeyBytes', () {
    test('control letters, either case or written with ^', () {
      expect(tmuxKeyBytes('C-a'), [0x01]);
      expect(tmuxKeyBytes('C-B'), [0x02]);
      expect(tmuxKeyBytes('c-s'), [0x13]);
      expect(tmuxKeyBytes('^x'), [0x18]);
      expect(tmuxKeyBytes('  C-a  '), [0x01]);
    });

    test('control with space and punctuation', () {
      expect(tmuxKeyBytes('C-Space'), [0x00]);
      expect(tmuxKeyBytes('C-@'), [0x00]);
      expect(tmuxKeyBytes(r'C-\'), [0x1c]);
      expect(tmuxKeyBytes('C-]'), [0x1d]);
      expect(tmuxKeyBytes('C-_'), [0x1f]);
      expect(tmuxKeyBytes('C-/'), [0x1f]);
      expect(tmuxKeyBytes('C-?'), [0x7f]);
    });

    test('meta adds an escape, alone or with control', () {
      expect(tmuxKeyBytes('M-a'), [0x1b, 0x61]);
      expect(tmuxKeyBytes('M-Space'), [0x1b, 0x20]);
      expect(tmuxKeyBytes('C-M-a'), [0x1b, 0x01]);
      expect(tmuxKeyBytes('M-C-a'), [0x1b, 0x01]);
    });

    test('plain characters and named keys', () {
      expect(tmuxKeyBytes('`'), [0x60]);
      expect(tmuxKeyBytes('Escape'), [0x1b]);
      expect(tmuxKeyBytes('ö'), utf8.encode('ö'));
    });

    test('rejects what a terminal cannot send', () {
      for (final spec in ['', 'C-', 'M-', 'C-1', 'C-Escape', 'Hyper-a', 'ab']) {
        expect(tmuxKeyBytes(spec), isNull, reason: spec);
      }
    });
  });

  group('SavedHost tmux prefix', () {
    test('built-in prefixes keep their bytes', () {
      expect(buildHost('a').tmuxPrefix, [0x02]);
      expect(
        buildHost(
          'a',
        ).copyWith(tmuxPrefixKey: TmuxPrefixKey.controlA).tmuxPrefix,
        [0x01],
      );
    });

    test('a custom prefix survives JSON and sends its bytes', () {
      final host = buildHost('a').copyWith(
        tmuxPrefixKey: TmuxPrefixKey.custom,
        tmuxCustomPrefix: 'C-Space',
      );
      final decoded = SavedHost.fromJson(
        jsonDecode(jsonEncode(host.toJson())) as Map<String, Object?>,
      );
      expect(decoded.tmuxPrefixKey, TmuxPrefixKey.custom);
      expect(decoded.tmuxCustomPrefix, 'C-Space');
      expect(decoded.tmuxPrefix, [0x00]);
    });

    test('an unreadable custom prefix falls back to Ctrl-B', () {
      final host = buildHost('a').copyWith(
        tmuxPrefixKey: TmuxPrefixKey.custom,
        tmuxCustomPrefix: 'nonsense',
      );
      expect(host.tmuxPrefix, [0x02]);
    });
  });
}
