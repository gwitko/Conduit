import 'package:conduit/features/terminal/data/ssh_client_factory.dart';
import 'package:dartssh2/dartssh2.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('offers AES-GCM after the default ciphers (#203)', () {
    final defaults = const SSHAlgorithms().cipher;
    expect(sshCiphers.take(defaults.length), defaults);
    expect(sshCiphers.skip(defaults.length), [
      SSHCipherType.aes256gcm,
      SSHCipherType.aes128gcm,
    ]);
  });
}
