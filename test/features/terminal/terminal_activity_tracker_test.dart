import 'package:conduit/features/terminal/presentation/terminal_home_widget.dart';
import 'package:conduit_vt/conduit_vt.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2026, 12, 7, 12);
  DateTime at(int seconds) => start.add(Duration(seconds: seconds));

  group('TerminalActivityTracker', () {
    test('becomes working after repeated screen changes', () {
      final tracker = TerminalActivityTracker()..reset(0);
      tracker.sample(1, at(1));
      tracker.sample(2, at(2));
      expect(tracker.working, isFalse);
      tracker.sample(3, at(3));
      expect(tracker.working, isTrue);
    });

    test('reports waiting once after going quiet', () {
      final tracker = TerminalActivityTracker()..reset(0);
      for (var i = 1; i <= 5; i++) {
        tracker.sample(i, at(i));
      }
      expect(tracker.sample(5, at(10)), isFalse);
      expect(tracker.sample(5, at(20)), isTrue);
      expect(tracker.waiting, isTrue);
      expect(tracker.working, isFalse);
      expect(tracker.sample(5, at(40)), isFalse);
    });

    test('a single change, like a clock tick, is not work', () {
      final tracker = TerminalActivityTracker()..reset(0);
      tracker.sample(1, at(1));
      tracker.sample(1, at(30));
      tracker.sample(2, at(60));
      expect(tracker.working, isFalse);
      expect(tracker.sample(2, at(120)), isFalse);
    });

    test('a bell means waiting, even from a quiet session (#130)', () {
      final tracker = TerminalActivityTracker()..reset(0);
      expect(tracker.bell(at(1)), isTrue);
      expect(tracker.waiting, isTrue);
      for (var i = 2; i <= 4; i++) {
        tracker.sample(i, at(i));
      }
      expect(tracker.working, isTrue);
      expect(tracker.bell(at(60)), isTrue);
      expect(tracker.working, isFalse);
      expect(tracker.waiting, isTrue);
    });

    test('a burst of bells notifies once', () {
      final tracker = TerminalActivityTracker()..reset(0);
      expect(tracker.bell(at(1)), isTrue);
      expect(tracker.bell(at(2)), isFalse);
      expect(tracker.bell(at(20)), isFalse);
      expect(tracker.bell(at(60)), isTrue);
    });

    test('a bell right after a program notification does not notify', () {
      final tracker = TerminalActivityTracker()..reset(0);
      tracker.notified(at(1));
      expect(tracker.waiting, isTrue);
      expect(tracker.bell(at(2)), isFalse);
      expect(tracker.bell(at(60)), isTrue);
    });

    test('new work after waiting clears waiting', () {
      final tracker = TerminalActivityTracker()..reset(0);
      for (var i = 1; i <= 3; i++) {
        tracker.sample(i, at(i));
      }
      tracker.sample(3, at(30));
      expect(tracker.waiting, isTrue);
      for (var i = 4; i <= 6; i++) {
        tracker.sample(i, at(30 + i));
      }
      expect(tracker.working, isTrue);
      expect(tracker.waiting, isFalse);
    });
  });

  test('visibleLines returns the screen without trailing blank rows', () {
    final terminal = Terminal(maxLines: 100)..resize(20, 5);
    terminal.write('one\r\ntwo\r\n');
    expect(TerminalHomeWidget.visibleLines(terminal), ['one', 'two']);
  });
}
