import 'package:conduit/features/terminal/presentation/terminal_session_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_doubles.dart';

const _tailscaleBanner =
    '# Tailscale SSH requires an additional check.\n'
    '# To authenticate, visit: https://login.tailscale.com/a/abc123\n';

String _screen(TerminalSessionController controller) {
  final buffer = controller.terminal.buffer;
  return [
    for (var i = 0; i < buffer.height; i++) buffer.lines[i].getText(),
  ].join('\n');
}

void main() {
  group('terminalBannerText', () {
    test('uses CRLF and ends with one line break', () {
      expect(terminalBannerText('a\nb\r\n\n\n'), 'a\r\nb\r\n');
    });

    test('drops escape sequences and other control characters', () {
      expect(
        terminalBannerText('\x1b]0;pwned\x07hi\x1b[2J'),
        ']0;pwnedhi[2J\r\n',
      );
      expect(terminalBannerText('tab\there'), 'tab\there\r\n');
    });

    test('is empty for a blank banner', () {
      expect(terminalBannerText('\n \n'), isEmpty);
    });
  });

  group('terminalBannerLink', () {
    test('finds an https link without trailing punctuation', () {
      expect(
        terminalBannerLink(_tailscaleBanner),
        'https://login.tailscale.com/a/abc123',
      );
      expect(
        terminalBannerLink('Sign in (https://example.com/x).'),
        'https://example.com/x',
      );
    });

    test('ignores plain http and text without links', () {
      expect(terminalBannerLink('see http://example.com'), isNull);
      expect(terminalBannerLink('Authorized users only'), isNull);
    });
  });

  test(
    'the banner stays above the shell and its link is offered (#152)',
    () async {
      final controller = TerminalSessionController(
        host: buildHost('tailscale'),
        repository: ImmediateTerminalRepository(
          TrackableTerminalSession(),
          banners: const [_tailscaleBanner],
        ),
      );
      addTearDown(controller.dispose);
      final links = <String>[];
      final subscription = controller.bannerLinks.listen(links.add);
      addTearDown(subscription.cancel);

      await controller.connect();
      await Future<void>.delayed(Duration.zero);

      expect(links, ['https://login.tailscale.com/a/abc123']);
      final screen = _screen(controller);
      expect(screen, contains('# Tailscale SSH requires an additional check.'));
      expect(screen, isNot(contains('Connecting to')));
    },
  );
}
