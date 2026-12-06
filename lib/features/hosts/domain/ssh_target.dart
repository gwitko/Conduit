import 'package:conduit/features/hosts/domain/saved_host.dart';

/// Port used when an `ssh://` link does not name one.
const int defaultSshPort = 22;

/// Longest label accepted from an external link.
const int _maxLabelLength = 100;

/// Whitespace and control characters never belong in a user name taken from a
/// link.
final RegExp _invalidUserCharacters = RegExp(r'[\x00-\x1F\x7F\s]');

/// Characters that cannot appear in a host name taken from a link.
final RegExp _invalidHostCharacters = RegExp(r'[\x00-\x1F\x7F\s/\\@?#]');

final RegExp _controlCharacters = RegExp(r'[\x00-\x1F\x7F]+');

/// A connection target parsed from an `ssh://` link.
///
/// Deliberately carries no credentials: a link may name a user, host and port,
/// never a password, passphrase or key material.
class SshTarget {
  const SshTarget({
    required this.host,
    this.port = defaultSshPort,
    this.username = '',
    this.name = '',
    this.hostId = '',
  });

  final String host;
  final int port;
  final String username;

  /// Optional label, from a `name` query parameter or the URL fragment
  /// (`ssh://user@host:port/#label`).
  final String name;

  /// Optional saved-host id, from an `id` query parameter.
  final String hostId;

  bool get hasName => name.isNotEmpty;
  bool get hasUsername => username.isNotEmpty;

  String get endpoint => hasUsername ? '$username@$host:$port' : '$host:$port';
  String get label => hasName ? name : endpoint;

  /// Parses `ssh://[user@]host[:port][/][#label]`, accepting the `name` and
  /// `id` query parameters. Returns null for anything else, including a link
  /// whose userinfo carries a password.
  static SshTarget? tryParse(String? link) {
    final raw = link?.trim() ?? '';
    if (raw.isEmpty) {
      return null;
    }

    final Uri uri;
    try {
      uri = Uri.parse(raw);
    } on FormatException {
      return null;
    }

    // Only the scheme other SSH clients already emit.
    if (uri.scheme != 'ssh' || !uri.hasAuthority) {
      return null;
    }

    final host = _decode(uri.host);
    if (host == null || host.isEmpty || _invalidHostCharacters.hasMatch(host)) {
      return null;
    }

    // Uri reports a port only when the link names a non-zero one.
    final port = uri.hasPort ? uri.port : defaultSshPort;
    if (port < 1 || port > 65535) {
      return null;
    }

    final username = _username(uri);
    if (username == null) {
      return null;
    }

    return SshTarget(
      host: host,
      port: port,
      username: username,
      name: _label(uri),
      hostId: (uri.queryParameters['id'] ?? '').trim(),
    );
  }

  /// The user part of `userinfo`, decoded. Anything after a `:` is dropped
  /// unread: credentials in a link are not trusted.
  static String? _username(Uri uri) {
    final decoded = _decode(uri.userInfo.split(':').first);
    if (decoded == null) {
      return null;
    }
    if (decoded.isNotEmpty && _invalidUserCharacters.hasMatch(decoded)) {
      return null;
    }
    return decoded;
  }

  static String _label(Uri uri) {
    final queryName = (uri.queryParameters['name'] ?? '').trim();
    final raw = queryName.isNotEmpty
        ? queryName
        : (_decode(uri.fragment) ?? '');
    final cleaned = raw.replaceAll(_controlCharacters, ' ').trim();
    return cleaned.length <= _maxLabelLength
        ? cleaned
        : cleaned.substring(0, _maxLabelLength).trim();
  }

  static String? _decode(String value) {
    try {
      return Uri.decodeComponent(value);
    } on ArgumentError {
      return null;
    }
  }

  @override
  String toString() => 'SshTarget($endpoint, name: $name, hostId: $hostId)';
}

/// The saved machine a link points at, if Conduit already knows it.
///
/// A link that names a saved-host id wins; otherwise the match is on host and
/// port, and on the user name when the link names one. The caller still has to
/// confirm, so this only decides whether to offer Connect instead of creating a
/// duplicate.
SavedHost? findSavedHostForTarget(List<SavedHost> hosts, SshTarget target) {
  if (target.hostId.isNotEmpty) {
    for (final host in hosts) {
      if (!host.isLocal && host.id == target.hostId) {
        return host;
      }
    }
  }

  final hostName = target.host.toLowerCase();
  final userName = target.username.toLowerCase();
  for (final host in hosts) {
    if (host.isLocal || host.host.toLowerCase() != hostName) {
      continue;
    }
    if (host.port != target.port) {
      continue;
    }
    if (userName.isNotEmpty && host.username.toLowerCase() != userName) {
      continue;
    }
    return host;
  }
  return null;
}
