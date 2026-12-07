import 'package:conduit/features/terminal/presentation/terminal_keyboard_controller.dart';
import 'package:conduit_vt/conduit_vt.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? send(
    TerminalKey key, {
    bool ctrl = false,
    bool alt = false,
    bool shift = false,
  }) {
    final terminal = Terminal();
    final controller = TerminalKeyboardController(defaultInputHandler);
    controller
      ..ctrl = ctrl
      ..alt = alt;
    return controller(
      TerminalKeyboardEvent(
        key: key,
        shift: shift,
        ctrl: false,
        alt: false,
        state: terminal,
        altBuffer: false,
        platform: TerminalTargetPlatform.android,
      ),
    );
  }

  test('Alt and Ctrl arrows send distinct xterm sequences (#176)', () {
    expect(send(TerminalKey.arrowUp, alt: true), '\x1b[1;3A');
    expect(send(TerminalKey.arrowUp, ctrl: true), '\x1b[1;5A');
    expect(send(TerminalKey.arrowLeft, alt: true), '\x1b[1;3D');
    expect(send(TerminalKey.arrowLeft, ctrl: true), '\x1b[1;5D');
    expect(send(TerminalKey.arrowRight, ctrl: true, alt: true), '\x1b[1;7C');
    expect(send(TerminalKey.home, alt: true), '\x1b[1;3H');
  });

  test('plain arrows still use the keytab', () {
    expect(send(TerminalKey.arrowDown), '\x1b[B');
  });

  test('latched modifiers clear after one key', () {
    final terminal = Terminal();
    final controller = TerminalKeyboardController(defaultInputHandler)
      ..alt = true;
    TerminalKeyboardEvent event() => TerminalKeyboardEvent(
      key: TerminalKey.arrowUp,
      shift: false,
      ctrl: false,
      alt: false,
      state: terminal,
      altBuffer: false,
      platform: TerminalTargetPlatform.android,
    );
    expect(controller(event()), '\x1b[1;3A');
    expect(controller.alt, isFalse);
    expect(controller(event()), '\x1b[A');
  });
}
