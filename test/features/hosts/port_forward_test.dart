import 'package:conduit/features/hosts/domain/port_forward.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PortForward.parse (#169)', () {
    test('reads ssh -L/-R/-D syntax', () {
      expect(
        PortForward.parse('L 8080:localhost:80'),
        const PortForward(
          type: PortForwardType.local,
          bindPort: 8080,
          targetHost: 'localhost',
          targetPort: 80,
        ),
      );
      expect(
        PortForward.parse('-R0.0.0.0:9000:10.0.0.5:3000'),
        const PortForward(
          type: PortForwardType.remote,
          bindHost: '0.0.0.0',
          bindPort: 9000,
          targetHost: '10.0.0.5',
          targetPort: 3000,
        ),
      );
      expect(
        PortForward.parse(' d 1080 '),
        const PortForward(type: PortForwardType.dynamic, bindPort: 1080),
      );
    });

    test('handles bracketed IPv6 and round-trips through spec', () {
      final forward = PortForward.parse('L [::1]:5432:[fd00::2]:5432');
      expect(forward.bindHost, '::1');
      expect(forward.targetHost, 'fd00::2');
      expect(PortForward.parse(forward.spec), forward);
      expect(forward.spec, 'L [::1]:5432:[fd00::2]:5432');
    });

    test('binds to loopback by default', () {
      expect(PortForward.parse('L 1:h:2').effectiveBindHost, '127.0.0.1');
      expect(PortForward.parse('R 1:h:2').effectiveBindHost, 'localhost');
      expect(PortForward.parse('D 1080').effectiveBindHost, '127.0.0.1');
    });

    test('rejects malformed lines', () {
      for (final bad in [
        'X 80',
        'L 8080',
        'L 8080:localhost',
        'L 8080::80',
        'L 70000:h:80',
        'L 8080:h:0',
        'D 1:2:3',
        'L [::1:80:h:80',
      ]) {
        expect(
          () => PortForward.parse(bad),
          throwsFormatException,
          reason: bad,
        );
      }
    });

    test('parseLines skips blanks and names the bad line', () {
      expect(PortForward.parseLines('\nL 1:h:2\n\nD 3\n'), hasLength(2));
      expect(
        () => PortForward.parseLines('L 1:h:2\nnope'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            startsWith('Line 2:'),
          ),
        ),
      );
    });
  });

  test('forwards survive a SavedHost JSON round trip', () {
    final forwards = PortForward.parseLines('L 8080:localhost:80\nD 1080');
    final host = SavedHost(
      id: 'h',
      name: 'box',
      host: 'example.com',
      port: 22,
      username: 'me',
      authMethod: SshAuthMethod.password,
      portForwards: forwards,
    );
    expect(SavedHost.fromJson(host.toJson()).portForwards, forwards);
    expect(SavedHost.fromJson(const {'id': 'x'}).portForwards, isEmpty);
    expect(
      SavedHost.fromJson(const {
        'id': 'x',
        'portForwards': [
          {'type': 'bogus', 'bindPort': 1},
          'junk',
          {'type': 'dynamic', 'bindPort': 1080},
        ],
      }).portForwards,
      [const PortForward(type: PortForwardType.dynamic, bindPort: 1080)],
    );
  });
}
