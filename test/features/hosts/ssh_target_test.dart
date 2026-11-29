import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/domain/ssh_target.dart';
import 'package:flutter_test/flutter_test.dart';

SavedHost savedHost({
  String id = 'host-1',
  String name = 'Build box',
  String host = 'example.com',
  int port = 2222,
  String username = 'alice',
  bool isLocal = false,
}) {
  return SavedHost(
    id: id,
    name: name,
    host: host,
    port: port,
    username: username,
    authMethod: SshAuthMethod.password,
    password: 'secret',
    isLocal: isLocal,
  );
}

void main() {
  group('SshTarget.tryParse', () {
    test('parses user, host and port', () {
      final target = SshTarget.tryParse('ssh://alice@example.com:2222');

      expect(target, isNotNull);
      expect(target!.username, 'alice');
      expect(target.host, 'example.com');
      expect(target.port, 2222);
      expect(target.name, isEmpty);
      expect(target.endpoint, 'alice@example.com:2222');
    });

    test('defaults the port to 22', () {
      expect(SshTarget.tryParse('ssh://example.com')!.port, 22);
      expect(SshTarget.tryParse('ssh://example.com/')!.port, 22);
    });

    test('treats a zero port as absent', () {
      expect(SshTarget.tryParse('ssh://example.com:0')!.port, 22);
    });

    test('decodes the nickname fragment', () {
      final target = SshTarget.tryParse(
        'ssh://alice@example.com:2222/#Build%20box',
      );

      expect(target!.name, 'Build box');
      expect(target.label, 'Build box');
    });

    test('prefers the name query parameter over the fragment', () {
      final target = SshTarget.tryParse(
        'ssh://alice@example.com:2222/?name=Spare#Build%20box',
      );

      expect(target!.name, 'Spare');
    });

    test('reads the name and id query parameters', () {
      final target = SshTarget.tryParse(
        'ssh://alice@example.com:2222/?name=Build+box&id=abc-123',
      );

      expect(target!.name, 'Build box');
      expect(target.hostId, 'abc-123');
    });

    test('keeps IPv6 literals unbracketed', () {
      final target = SshTarget.tryParse('ssh://alice@[2001:db8::1]:2222');

      expect(target!.host, '2001:db8::1');
      expect(target.port, 2222);
      expect(target.username, 'alice');
    });

    test('decodes a percent-encoded user name', () {
      expect(
        SshTarget.tryParse('ssh://alice%40corp@example.com')!.username,
        'alice@corp',
      );
    });

    test('accepts a link without a user name', () {
      final target = SshTarget.tryParse('ssh://example.com:2200');

      expect(target!.username, isEmpty);
      expect(target.endpoint, 'example.com:2200');
      expect(target.label, 'example.com:2200');
    });

    test('accepts an empty user name', () {
      expect(SshTarget.tryParse('ssh://@example.com')!.username, isEmpty);
    });

    test('drops a password in the userinfo instead of keeping it', () {
      final target = SshTarget.tryParse('ssh://alice:hunter2@example.com');

      expect(target!.username, 'alice');
      expect(target.endpoint, 'alice@example.com:22');
    });

    test('ignores unknown query parameters', () {
      final target = SshTarget.tryParse(
        'ssh://example.com?password=hunter2&privateKey=abc',
      );

      expect(target, isNotNull);
      expect(target!.username, isEmpty);
      expect(target.name, isEmpty);
    });

    test('accepts an upper-case scheme', () {
      expect(SshTarget.tryParse('SSH://example.com')!.host, 'example.com');
    });

    test('trims surrounding whitespace', () {
      expect(SshTarget.tryParse('  ssh://example.com  ')!.host, 'example.com');
    });

    test('rejects other schemes and plain hosts', () {
      expect(SshTarget.tryParse('http://example.com'), isNull);
      expect(SshTarget.tryParse('sftp://example.com'), isNull);
      expect(SshTarget.tryParse('example.com'), isNull);
      expect(SshTarget.tryParse('ssh:example.com'), isNull);
    });

    test('rejects malformed or incomplete links', () {
      expect(SshTarget.tryParse(null), isNull);
      expect(SshTarget.tryParse(''), isNull);
      expect(SshTarget.tryParse('   '), isNull);
      expect(SshTarget.tryParse('ssh://'), isNull);
      expect(SshTarget.tryParse('ssh://example.com:notaport'), isNull);
      expect(SshTarget.tryParse('ssh://example.com:65536'), isNull);
      expect(SshTarget.tryParse('ssh://example.com:-1'), isNull);
      expect(SshTarget.tryParse('ssh://[2001:db8::1'), isNull);
      expect(SshTarget.tryParse('ssh://exa mple.com'), isNull);
      expect(SshTarget.tryParse('ssh://al ice@example.com'), isNull);
    });

    test('caps an over-long label', () {
      final target = SshTarget.tryParse('ssh://example.com/#${'x' * 400}');

      expect(target!.name.length, 100);
    });
  });

  group('findSavedHostForTarget', () {
    test('matches on host, port and user', () {
      final hosts = [savedHost()];
      final target = SshTarget.tryParse('ssh://alice@example.com:2222')!;

      expect(findSavedHostForTarget(hosts, target)?.id, 'host-1');
    });

    test('matches ignoring case', () {
      final hosts = [savedHost()];
      final target = SshTarget.tryParse('ssh://Alice@Example.COM:2222')!;

      expect(findSavedHostForTarget(hosts, target)?.id, 'host-1');
    });

    test('ignores the user name when the link has none', () {
      final hosts = [savedHost()];
      final target = SshTarget.tryParse('ssh://example.com:2222')!;

      expect(findSavedHostForTarget(hosts, target)?.id, 'host-1');
    });

    test('does not match a different port, host or user', () {
      final hosts = [savedHost()];

      expect(
        findSavedHostForTarget(
          hosts,
          SshTarget.tryParse('ssh://alice@example.com:22')!,
        ),
        isNull,
      );
      expect(
        findSavedHostForTarget(
          hosts,
          SshTarget.tryParse('ssh://alice@other.example.com:2222')!,
        ),
        isNull,
      );
      expect(
        findSavedHostForTarget(
          hosts,
          SshTarget.tryParse('ssh://bob@example.com:2222')!,
        ),
        isNull,
      );
    });

    test('matches a saved host id from the link', () {
      final hosts = [savedHost(id: 'abc-123', port: 22)];
      final target = SshTarget.tryParse('ssh://example.com/?id=abc-123')!;

      expect(findSavedHostForTarget(hosts, target)?.id, 'abc-123');
    });

    test('never matches a local shell entry', () {
      final hosts = [
        savedHost(host: 'localhost', port: 22, username: 'root', isLocal: true),
      ];
      final target = SshTarget.tryParse('ssh://root@localhost:22')!;

      expect(findSavedHostForTarget(hosts, target), isNull);
    });

    test('returns null for an empty list', () {
      expect(
        findSavedHostForTarget(
          const [],
          SshTarget.tryParse('ssh://example.com')!,
        ),
        isNull,
      );
    });
  });
}
