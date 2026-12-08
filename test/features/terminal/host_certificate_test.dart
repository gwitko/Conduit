import 'dart:convert';

import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/terminal/data/ssh_client_factory.dart';
import 'package:conduit/features/terminal/domain/cert_authority.dart';
import 'package:conduit/features/terminal/domain/host_key_verifier.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:dartssh2/dartssh2.dart';
import 'package:flutter_test/flutter_test.dart';

// Made with ssh-keygen (#153).
const caKey =
    'AAAAC3NzaC1lZDI1NTE5AAAAIEbmCdB1xqezfQlGxsS5FeQYUM9nYI7E5MAfoB3vmG1M';
const rsaCaKey =
    'AAAAB3NzaC1yc2EAAAADAQABAAABAQDOg/ZdUC8yNYre0MzmasLRtEWIAB31hEu5DjbNFxDjoL3kIUWwrHOe5tYwGtwhUevtEhMVHwLK1NgBKCWBPQHwcEE1dYPA72zyVhAa9d58rHZ6weGIopNZKkNvahmU7/RnYc42sP3JJ4chuoQB46i/0uhAjPAmBQUAGJEI+ePAZYWcVNfcG1vHdvSLnT9nhB7vBIc3PYwUm6m8uiz5yui94w3hga+4uMOusrigKrlT5GAkX2EteUXH1SWmSYizPjghFRPNlyjuVmFGQcasd0ik+ObwxfUSsJJWIaETX3RFFBDrvlYfrru9Pv+CErK6JY2GxoUGUMnRY4hRbwVPoB0B';
// ed25519 host key signed by caKey for localhost,test.example, forever.
const edCert =
    'AAAAIHNzaC1lZDI1NTE5LWNlcnQtdjAxQG9wZW5zc2guY29tAAAAIMlec0N/5DVko6Kujac7vu8Mx0C7kV7k4Nr/PXlt7LKHAAAAIGGJESy+awKtyklIidn+tcRnvb/mq8uAdPm+cDc4N8xWAAAAAAAAAAAAAAACAAAAB2hvc3QtZWQAAAAdAAAACWxvY2FsaG9zdAAAAAx0ZXN0LmV4YW1wbGUAAAAAAAAAAP//////////AAAAAAAAAAAAAAAAAAAAMwAAAAtzc2gtZWQyNTUxOQAAACBG5gnQdcans30JRsbEuRXkGFDPZ2COxOTAH6Ad75htTAAAAFMAAAALc3NoLWVkMjU1MTkAAABAO+zKzm9mGimZDpd357CPTfc3ydQcQVdM2PMjw55T757sN+P+ZvoGuzT4UOdZ0GUa+vks72zCV4bMxHDhWvE7AA==';
const edKey =
    'AAAAC3NzaC1lZDI1NTE5AAAAIGGJESy+awKtyklIidn+tcRnvb/mq8uAdPm+cDc4N8xW';
// ecdsa host key signed by rsaCaKey for localhost, 2020-01-01..2030-01-01.
const ecCert =
    'AAAAKGVjZHNhLXNoYTItbmlzdHAyNTYtY2VydC12MDFAb3BlbnNzaC5jb20AAAAgSFvDfqAddQq9/iRoV1dMH2A/OyuMQVMfmVBqEE2tWlsAAAAIbmlzdHAyNTYAAABBBARzAL4/1ZMP8uCfDO4/65uIMaZ2zWq7tCPZKIC6LQiL3in9vjHTTdtkNMuif5slzcSuk2JMAYxBQPvnBQgt0T4AAAAAAAAAAAAAAAIAAAAHaG9zdC1lYwAAAA0AAAAJbG9jYWxob3N0AAAAAF4L0vAAAAAAcNvKcAAAAAAAAAAAAAAAAAAAARcAAAAHc3NoLXJzYQAAAAMBAAEAAAEBAM6D9l1QLzI1it7QzOZqwtG0RYgAHfWES7kONs0XEOOgveQhRbCsc57m1jAa3CFR6+0SExUfAsrU2AEoJYE9AfBwQTV1g8DvbPJWEBr13nysdnrB4Yiik1kqQ29qGZTv9Gdhzjaw/cknhyG6hAHjqL/S6ECM8CYFBQAYkQj548BlhZxU19wbW8d29IudP2eEHu8Ehzc9jBSbqby6LPnK6L3jDeGBr7i4w66yuKAquVPkYCRfYS15RcfVJaZJiLM+OCEVE82XKO5WYUZBxqx3SKT45vDF9RKwklYhoRNfdEUUEOu+Vh+uu70+/4ISsroljYbGhQZQydFjiFFvBU+gHQEAAAEUAAAADHJzYS1zaGEyLTUxMgAAAQDH2LMl0nYHlSfQS/xUS3JLfwjOUZ8HmlknA5Nv51TobXcBVJvi5wnqezsnKNacH6cX0xcD5bN2vhYq/NOOTf1vXedCVUbUO7UjsuL1CXntPfeb8Z012trWfKUYy7xuuIjgKfSywbkDcub/VQmQBKuSuzGagX8fQPxIgjfqQXm0avAk789YQd7TqMkTxX3b5XIVsahh1SXhd4JI4mBfBNmHdYRNoajX5LWCrF+tdRo0/0+tU+nbf5ucMZXuCyrJlBMW0zMVGJlqYYQ4xbi3ZewQrdieN+UXE4IGEpq/aBXC53+DTGHNR0U84wBtWfBrAzqm+MvXUL2Pvreslzt7q+jE';
// A user certificate for alice signed by caKey.
const userCert =
    'AAAAIHNzaC1lZDI1NTE5LWNlcnQtdjAxQG9wZW5zc2guY29tAAAAIIt7cKB5XPL3SfwyO7OXIEQ+9n/lhr6o1qsMbwylY+eaAAAAIH/UDnKmhiEdos9i87oYcJF8hrdKqcaiZqq6wwCIz/+MAAAAAAAAAAAAAAABAAAABHVzZXIAAAAJAAAABWFsaWNlAAAAAAAAAAD//////////wAAAAAAAACCAAAAFXBlcm1pdC1YMTEtZm9yd2FyZGluZwAAAAAAAAAXcGVybWl0LWFnZW50LWZvcndhcmRpbmcAAAAAAAAAFnBlcm1pdC1wb3J0LWZvcndhcmRpbmcAAAAAAAAACnBlcm1pdC1wdHkAAAAAAAAADnBlcm1pdC11c2VyLXJjAAAAAAAAAAAAAAAzAAAAC3NzaC1lZDI1NTE5AAAAIEbmCdB1xqezfQlGxsS5FeQYUM9nYI7E5MAfoB3vmG1MAAAAUwAAAAtzc2gtZWQyNTUxOQAAAEDp56uOP/l5sEHx6CdjlAgdVhJYQpKJ+w4YaIZCXgp2dJT6HhY6icIjFNnpsinJOYn3EGPi/59ONUIZ0fKw4NwB';

SSHCertificate _cert(String value) =>
    SSHCertificate.decode(base64.decode(value));

CertAuthority _ca(String patterns, [String key = caKey]) =>
    CertAuthority.parse('@cert-authority $patterns ssh-ed25519 $key');

void main() {
  group('CertAuthority.parse', () {
    test('reads a known_hosts line and writes it back', () {
      final line =
          '@cert-authority *.example.com,localhost ssh-ed25519 $caKey My CA';
      final authority = CertAuthority.parse(line);
      expect(authority.patterns, '*.example.com,localhost');
      expect(authority.keyType, 'ssh-ed25519');
      expect(authority.comment, 'My CA');
      expect(authority.line, line);
      expect(authority.fingerprint, startsWith('SHA256:'));
    });

    test('the marker is optional', () {
      expect(CertAuthority.parse('* ssh-ed25519 $caKey').patterns, '*');
    });

    test('rejects bad lines', () {
      expect(
        () => CertAuthority.parse('@cert-authority *'),
        throwsFormatException,
      );
      expect(
        () => CertAuthority.parse('* ssh-rsa $caKey'),
        throwsFormatException,
      );
      expect(
        () => CertAuthority.parse('* ssh-ed25519 not-base64!'),
        throwsFormatException,
      );
      expect(
        () => CertAuthority.parse('@revoked * ssh-ed25519 $caKey'),
        throwsFormatException,
      );
    });

    test('parseLines skips blanks and comments and names the bad line', () {
      final text = '# my CAs\n\n* ssh-ed25519 $caKey\n';
      expect(CertAuthority.parseLines(text), hasLength(1));
      expect(
        () => CertAuthority.parseLines('* ssh-ed25519 $caKey\nnope'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            startsWith('Line 2'),
          ),
        ),
      );
    });
  });

  group('CertAuthority.matchesHost', () {
    test('globs, lists and case', () {
      final authority = _ca('*.example.com,db?.lan');
      expect(authority.matchesHost('web.example.com', 22), isTrue);
      expect(authority.matchesHost('WEB.Example.com', 2222), isTrue);
      expect(authority.matchesHost('example.com', 22), isFalse);
      expect(authority.matchesHost('db1.lan', 22), isTrue);
      expect(authority.matchesHost('db10.lan', 22), isFalse);
    });

    test('negation wins', () {
      final authority = _ca('*.example.com,!secret.example.com');
      expect(authority.matchesHost('web.example.com', 22), isTrue);
      expect(authority.matchesHost('secret.example.com', 22), isFalse);
    });

    test('bracketed patterns match only their port', () {
      final authority = _ca('[*.example.com]:2222');
      expect(authority.matchesHost('web.example.com', 2222), isTrue);
      expect(authority.matchesHost('web.example.com', 22), isFalse);
    });
  });

  group('checkHostCertificate', () {
    String? check(
      String cert, {
      String host = 'localhost',
      List<CertAuthority>? authorities,
      DateTime? now,
    }) => checkHostCertificate(
      certificate: _cert(cert),
      host: host,
      port: 22,
      authorities: authorities ?? [_ca('*')],
      now: now,
    );

    test('trusts a valid certificate from a trusted CA', () {
      expect(check(edCert), isNull);
      expect(check(edCert, host: 'TEST.example'), isNull);
    });

    test('refuses an untrusted CA, or one not trusted for this host', () {
      expect(check(edCert, authorities: const []), isNotNull);
      expect(check(edCert, authorities: [_ca('*.other.net')]), isNotNull);
    });

    test('refuses a host the certificate does not name', () {
      expect(check(edCert, host: 'evil.example'), contains('not valid for'));
    });

    test('refuses outside the validity window', () {
      final rsaCa = CertAuthority.parse('* ssh-rsa $rsaCaKey');
      expect(
        check(ecCert, authorities: [rsaCa], now: DateTime.utc(2025)),
        isNull,
      );
      expect(
        check(ecCert, authorities: [rsaCa], now: DateTime.utc(2031)),
        contains('expired'),
      );
    });

    test('refuses a user certificate', () {
      expect(check(userCert, host: 'alice'), 'not a host certificate');
    });
  });

  group('SshClientFactory.verifyHostKey', () {
    const host = SavedHost(
      id: 'h',
      name: 'Host',
      host: 'localhost',
      port: 22,
      username: 'me',
      authMethod: SshAuthMethod.password,
    );

    test('a trusted certificate needs no prompt', () async {
      final verifier = _RecordingVerifier();
      final factory = SshClientFactory(verifier);
      final ok = await factory.verifyHostKey(
        host,
        'ssh-ed25519-cert-v01@openssh.com',
        base64.decode(edCert),
        [_ca('localhost')],
      );
      expect(ok, isTrue);
      expect(verifier.calls, isEmpty);
    });

    test('an untrusted certificate falls back to its plain key', () async {
      final verifier = _RecordingVerifier();
      final factory = SshClientFactory(verifier);
      final ok = await factory.verifyHostKey(
        host,
        'ssh-ed25519-cert-v01@openssh.com',
        base64.decode(edCert),
        const [],
      );
      expect(ok, isTrue);
      final digest = crypto.md5.convert(base64.decode(edKey)).bytes;
      final md5 = digest
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join(':');
      expect(verifier.calls, ['localhost:22 ssh-ed25519 MD5:$md5']);
    });

    test('a plain key goes to the verifier as before', () async {
      final verifier = _RecordingVerifier();
      final factory = SshClientFactory(verifier);
      await factory.verifyHostKey(host, 'ssh-ed25519', base64.decode(edKey), [
        _ca('*'),
      ]);
      expect(
        verifier.calls.single,
        startsWith('localhost:22 ssh-ed25519 MD5:'),
      );
    });
  });
}

class _RecordingVerifier implements HostKeyVerifier {
  final calls = <String>[];

  @override
  Future<bool> verify({
    required String host,
    required int port,
    required String type,
    required String fingerprint,
  }) async {
    calls.add('$host:$port $type $fingerprint');
    return true;
  }

  @override
  Future<List<HostKeyRecord>> loadTrustedKeys() async => [];

  @override
  Future<void> saveTrustedKeys(List<HostKeyRecord> records) async {}

  @override
  Future<void> removeTrustedKey(String host, int port) async {}

  @override
  Future<List<CertAuthority>> loadCertAuthorities() async => const [];

  @override
  Future<void> saveCertAuthorities(List<CertAuthority> authorities) async {}
}
