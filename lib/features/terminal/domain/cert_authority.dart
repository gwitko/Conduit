import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:dartssh2/dartssh2.dart';

/// A certificate authority trusted to sign host keys (#153), as an OpenSSH
/// known_hosts line: `@cert-authority *.example.com ssh-ed25519 AAAA… comment`.
class CertAuthority {
  const CertAuthority({
    required this.patterns,
    required this.keyType,
    required this.key,
    this.comment = '',
  });

  /// Comma-separated host patterns with `*`, `?` and `!negation`, as in
  /// known_hosts. `[host]:port` patterns match only that port.
  final String patterns;
  final String keyType;

  /// Base64 of the CA's public key blob.
  final String key;
  final String comment;

  static const marker = '@cert-authority';

  /// Parses a known_hosts `@cert-authority` line. The marker may be left
  /// out. Throws [FormatException].
  factory CertAuthority.parse(String line) {
    var fields = line.trim().split(RegExp(r'\s+'));
    if (fields.isNotEmpty && fields.first == marker) {
      fields = fields.skip(1).toList();
    }
    if (fields.length < 3) {
      throw const FormatException(
        'Use: @cert-authority <hosts> <key type> <base64 key> [comment]',
      );
    }
    final patterns = fields[0];
    final keyType = fields[1];
    final key = fields[2];
    if (patterns.startsWith('@')) {
      throw const FormatException('Only @cert-authority lines are supported');
    }
    final Uint8List blob;
    try {
      blob = base64.decode(key);
    } on FormatException {
      throw const FormatException('The key is not valid base64');
    }
    final String blobType;
    try {
      blobType = SSHHostKey.getType(blob);
    } catch (_) {
      throw const FormatException('The key is not an SSH public key');
    }
    if (blobType != keyType) {
      throw FormatException('The key is $blobType, not $keyType');
    }
    if (SSHCertificate.isCertificateType(keyType)) {
      throw const FormatException('Use the CA public key, not a certificate');
    }
    return CertAuthority(
      patterns: patterns,
      keyType: keyType,
      key: key,
      comment: fields.skip(3).join(' '),
    );
  }

  /// Parses one authority per line, ignoring blank lines and `#` comments.
  /// Throws [FormatException] naming the first bad line.
  static List<CertAuthority> parseLines(String text) {
    final authorities = <CertAuthority>[];
    final lines = text.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      try {
        authorities.add(CertAuthority.parse(line));
      } on FormatException catch (error) {
        throw FormatException('Line ${i + 1}: ${error.message}');
      }
    }
    return authorities;
  }

  Uint8List get keyBlob => base64.decode(key);

  /// `SHA256:…` like `ssh-keygen -l`.
  String get fingerprint {
    final digest = crypto.sha256.convert(keyBlob).bytes;
    return 'SHA256:${base64.encode(digest).replaceAll('=', '')}';
  }

  /// The known_hosts line.
  String get line => [
    marker,
    patterns,
    keyType,
    key,
    if (comment.isNotEmpty) comment,
  ].join(' ');

  /// Whether this authority vouches for [host] on [port].
  bool matchesHost(String host, int port) {
    final name = host.toLowerCase();
    final bracketed = '[$name]:$port';
    var matched = false;
    for (final raw in patterns.toLowerCase().split(',')) {
      if (raw.isEmpty) continue;
      final negated = raw.startsWith('!');
      final pattern = negated ? raw.substring(1) : raw;
      // Like ssh: a bare pattern means port 22, but accept it for any port
      // so `*.example.com` covers machines on other ports too.
      final hit = pattern.startsWith('[')
          ? _glob(pattern, bracketed)
          : _glob(pattern, name);
      if (hit && negated) return false;
      if (hit) matched = true;
    }
    return matched;
  }

  static bool _glob(String pattern, String value) {
    final regex = StringBuffer('^');
    for (final char in pattern.split('')) {
      regex.write(switch (char) {
        '*' => '.*',
        '?' => '.',
        _ => RegExp.escape(char),
      });
    }
    regex.write(r'$');
    return RegExp(regex.toString()).hasMatch(value);
  }

  @override
  bool operator ==(Object other) =>
      other is CertAuthority &&
      other.patterns == patterns &&
      other.keyType == keyType &&
      other.key == key &&
      other.comment == comment;

  @override
  int get hashCode => Object.hash(patterns, keyType, key, comment);
}

/// Checks a host certificate against the trusted [authorities] the way
/// OpenSSH does: a host certificate, signed by an authority trusted for this
/// host, listing the host among its principals (or none), currently valid,
/// with no critical options. Returns null when it is trusted, otherwise why
/// not.
String? checkHostCertificate({
  required SSHCertificate certificate,
  required String host,
  required int port,
  required List<CertAuthority> authorities,
  DateTime? now,
}) {
  final caKey = base64.encode(certificate.signatureKey);
  final trusted = authorities.any(
    (authority) => authority.key == caKey && authority.matchesHost(host, port),
  );
  if (!trusted) return 'signed by an untrusted certificate authority';
  if (certificate.certificateType != SSHCertificate.hostCertificate) {
    return 'not a host certificate';
  }
  if (!certificate.verifySignature()) return 'bad certificate signature';
  if (!certificate.isValidAt(now ?? DateTime.now())) {
    return 'certificate expired or not yet valid';
  }
  if (certificate.principals.isNotEmpty &&
      !certificate.principals
          .map((principal) => principal.toLowerCase())
          .contains(host.toLowerCase())) {
    return 'certificate not valid for $host';
  }
  if (certificate.criticalOptions.isNotEmpty) {
    return 'unsupported critical options';
  }
  return null;
}
