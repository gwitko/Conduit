import 'dart:async';
import 'dart:convert';

import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/terminal/data/ssh_client_factory.dart';
import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/foundation.dart';

/// How adding a key to a machine went.
enum AuthorizeKeyResult { added, alreadyPresent }

/// Adds another device's public key to `~/.ssh/authorized_keys` on saved
/// machines, so a new phone or tablet can be let in from one that already
/// is (#135).
class AuthorizedKeysInstaller {
  AuthorizedKeysInstaller(this._factory);

  final SshClientFactory _factory;

  static const _alreadyPresentExit = 3;

  /// The key as one `type base64 [comment]` line, or null when [text] isn't
  /// an OpenSSH public key.
  static String? normalizePublicKey(String text) {
    final fields = text.trim().split(RegExp(r'\s+'));
    if (fields.length < 2) return null;
    final type = fields[0];
    final Uint8List blob;
    try {
      blob = base64.decode(fields[1]);
    } on FormatException {
      return null;
    }
    try {
      if (SSHHostKey.getType(blob) != type) return null;
    } catch (_) {
      return null;
    }
    return fields.join(' ');
  }

  /// A POSIX sh script that appends [key] unless it is already there, and
  /// keeps the file's last line intact. Exits 3 when it was present.
  @visibleForTesting
  static String installScript(String key) {
    final quoted = "'${key.replaceAll("'", r"'\''")}'";
    return '''
umask 077
mkdir -p "\$HOME/.ssh" || exit 1
f="\$HOME/.ssh/authorized_keys"
touch "\$f" || exit 1
if grep -qxF -- $quoted "\$f"; then exit $_alreadyPresentExit; fi
if [ -s "\$f" ] && [ -n "\$(tail -c 1 "\$f")" ]; then echo >> "\$f"; fi
printf '%s\\n' $quoted >> "\$f"
''';
  }

  /// Connects to [host] and adds [publicKey]. Throws on a failed connection
  /// or command.
  Future<AuthorizeKeyResult> install(SavedHost host, String publicKey) async {
    final key = normalizePublicKey(publicKey);
    if (key == null) throw const FormatException('Not an SSH public key');
    final client = await _factory.connect(host);
    try {
      // The script goes to sh on stdin, so the login shell (fish, say)
      // never has to parse it.
      final session = await client.execute('sh -s');
      final stderr = StringBuffer();
      final drained = Future.wait([
        session.stdout.drain<void>(),
        session.stderr
            .cast<List<int>>()
            .transform(utf8.decoder)
            .forEach(stderr.write),
      ]);
      session.write(Uint8List.fromList(utf8.encode(installScript(key))));
      await session.stdin.close();
      await session.done;
      await drained;
      return switch (session.exitCode) {
        0 => AuthorizeKeyResult.added,
        _alreadyPresentExit => AuthorizeKeyResult.alreadyPresent,
        final code => throw StateError(
          stderr.toString().trim().isEmpty
              ? 'authorized_keys update failed (exit $code)'
              : stderr.toString().trim(),
        ),
      };
    } finally {
      client.close();
    }
  }
}
