import 'dart:io';

import 'package:conduit/core/qr/qr_code.dart';
import 'package:conduit/features/terminal/data/authorized_keys_installer.dart';
import 'package:flutter_test/flutter_test.dart';

const _key =
    'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl';

void main() {
  group('normalizePublicKey', () {
    test('accepts a key line and tidies whitespace', () {
      expect(
        AuthorizedKeysInstaller.normalizePublicKey('  $_key   new phone \n'),
        '$_key new phone',
      );
    });

    test('rejects other text', () {
      expect(AuthorizedKeysInstaller.normalizePublicKey(''), isNull);
      expect(AuthorizedKeysInstaller.normalizePublicKey('hello world'), isNull);
      expect(
        AuthorizedKeysInstaller.normalizePublicKey(
          _key.replaceFirst('ssh-ed25519', 'ssh-rsa'),
        ),
        isNull,
      );
      expect(
        AuthorizedKeysInstaller.normalizePublicKey(
          '-----BEGIN OPENSSH PRIVATE KEY-----',
        ),
        isNull,
      );
    });
  });

  group('installScript', () {
    late Directory home;

    setUp(() => home = Directory.systemTemp.createTempSync('conduit_home'));
    tearDown(() => home.deleteSync(recursive: true));

    Future<int> run(String key) async {
      final process = await Process.start(
        'sh',
        ['-s'],
        environment: {'HOME': home.path},
      );
      process.stdin.write(AuthorizedKeysInstaller.installScript(key));
      await process.stdin.close();
      return process.exitCode;
    }

    File authorizedKeys() => File('${home.path}/.ssh/authorized_keys');

    test('creates the file, then leaves a present key alone', () async {
      expect(await run('$_key phone'), 0);
      expect(authorizedKeys().readAsStringSync(), '$_key phone\n');
      expect(await run('$_key phone'), 3);
      expect(authorizedKeys().readAsStringSync(), '$_key phone\n');
      if (!Platform.isWindows) {
        final mode = authorizedKeys().statSync().mode & 0x1ff;
        expect(mode, 0x180); // 0600
      }
    });

    test('keeps a last line without newline and quotes the comment', () async {
      Directory('${home.path}/.ssh').createSync();
      authorizedKeys().writeAsStringSync('ssh-ed25519 AAAA old');
      expect(await run("$_key it's \$(rm -rf ~) mine"), 0);
      expect(
        authorizedKeys().readAsStringSync(),
        "ssh-ed25519 AAAA old\n$_key it's \$(rm -rf ~) mine\n",
      );
    });
  }, skip: Platform.isWindows);

  test('a public key fits in a QR code', () {
    final qr = QrCode.encode('$_key me@phone');
    expect(qr.size, qr.version * 4 + 17);
    expect(qr.version, lessThanOrEqualTo(6));
  });
}
