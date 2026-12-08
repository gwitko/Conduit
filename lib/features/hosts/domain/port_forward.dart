/// The three kinds of SSH port forwarding, as `ssh -L`, `-R` and `-D`.
enum PortForwardType {
  /// A port on the phone reaches a host:port seen from the server.
  local('L'),

  /// A port on the server reaches a host:port seen from the phone.
  remote('R'),

  /// A SOCKS proxy on the phone that connects through the server.
  dynamic('D');

  const PortForwardType(this.letter);

  final String letter;
}

/// One port forward of a saved machine, active while a terminal session to
/// it is open.
class PortForward {
  const PortForward({
    required this.type,
    required this.bindPort,
    this.bindHost = '',
    this.targetHost = '',
    this.targetPort = 0,
  });

  final PortForwardType type;

  /// Listening address; empty means loopback.
  final String bindHost;
  final int bindPort;

  /// Destination; unused for [PortForwardType.dynamic].
  final String targetHost;
  final int targetPort;

  /// The listening address to use, defaulting to loopback like ssh does.
  String get effectiveBindHost => bindHost.isNotEmpty
      ? bindHost
      : (type == PortForwardType.remote ? 'localhost' : '127.0.0.1');

  /// Parses one line in ssh's syntax, with the type letter in front:
  /// `L [bind:]port:host:hostport`, `R [bind:]port:host:hostport` or
  /// `D [bind:]port`. A leading `-` and the space are optional, so
  /// `-L8080:localhost:80` works too. IPv6 addresses go in brackets.
  /// Throws [FormatException] with a short reason.
  factory PortForward.parse(String line) {
    final match = RegExp(
      r'^-?([LRD])\s*(\S+)$',
      caseSensitive: false,
    ).firstMatch(line.trim());
    if (match == null) {
      throw const FormatException(
        'Start with L, R or D, e.g. L 8080:localhost:80',
      );
    }
    final type = PortForwardType.values.firstWhere(
      (t) => t.letter == match.group(1)!.toUpperCase(),
    );
    final parts = _splitColons(match.group(2)!);

    if (type == PortForwardType.dynamic) {
      if (parts.length > 2) {
        throw const FormatException('D takes [address:]port, e.g. D 1080');
      }
      return PortForward(
        type: type,
        bindHost: parts.length == 2 ? parts[0] : '',
        bindPort: _port(parts.last),
      );
    }

    if (parts.length != 3 && parts.length != 4) {
      throw FormatException(
        '${type.letter} takes [address:]port:host:hostport, '
        'e.g. ${type.letter} 8080:localhost:80',
      );
    }
    final offset = parts.length - 3;
    final targetHost = parts[offset + 1];
    if (targetHost.isEmpty) throw const FormatException('Missing host');
    return PortForward(
      type: type,
      bindHost: offset == 1 ? parts[0] : '',
      bindPort: _port(parts[offset]),
      targetHost: targetHost,
      targetPort: _port(parts[offset + 2], allowZero: false),
    );
  }

  /// Parses one forward per line, ignoring blank lines. Throws
  /// [FormatException] naming the first bad line.
  static List<PortForward> parseLines(String text) {
    final forwards = <PortForward>[];
    final lines = text.split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].trim().isEmpty) continue;
      try {
        forwards.add(PortForward.parse(lines[i]));
      } on FormatException catch (error) {
        throw FormatException('Line ${i + 1}: ${error.message}');
      }
    }
    return forwards;
  }

  static String formatLines(List<PortForward> forwards) =>
      forwards.map((forward) => forward.spec).join('\n');

  /// The forward in the syntax [PortForward.parse] reads.
  String get spec {
    final bind = bindHost.isEmpty ? '' : '${_bracket(bindHost)}:';
    if (type == PortForwardType.dynamic) return 'D $bind$bindPort';
    return '${type.letter} $bind$bindPort:${_bracket(targetHost)}:$targetPort';
  }

  /// Short form for chips: `L 8080`, `R 9000`, `D 1080`.
  String get label => '${type.letter} $bindPort';

  Map<String, Object?> toJson() => {
    'type': type.name,
    'bindHost': bindHost,
    'bindPort': bindPort,
    'targetHost': targetHost,
    'targetPort': targetPort,
  };

  /// Returns null for an entry that can't be used.
  static PortForward? fromJson(Object? json) {
    if (json is! Map) return null;
    final type = PortForwardType.values
        .where((t) => t.name == json['type'])
        .firstOrNull;
    final bindPort = json['bindPort'];
    if (type == null || bindPort is! int) return null;
    return PortForward(
      type: type,
      bindHost: json['bindHost'] as String? ?? '',
      bindPort: bindPort,
      targetHost: json['targetHost'] as String? ?? '',
      targetPort: json['targetPort'] as int? ?? 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PortForward &&
      other.type == type &&
      other.bindHost == bindHost &&
      other.bindPort == bindPort &&
      other.targetHost == targetHost &&
      other.targetPort == targetPort;

  @override
  int get hashCode =>
      Object.hash(type, bindHost, bindPort, targetHost, targetPort);

  @override
  String toString() => 'PortForward($spec)';

  static String _bracket(String host) => host.contains(':') ? '[$host]' : host;

  /// Splits on `:` outside `[...]`, dropping the brackets.
  static List<String> _splitColons(String value) {
    final parts = <String>[];
    final current = StringBuffer();
    var inBrackets = false;
    for (final char in value.split('')) {
      if (char == '[' && !inBrackets) {
        inBrackets = true;
      } else if (char == ']' && inBrackets) {
        inBrackets = false;
      } else if (char == ':' && !inBrackets) {
        parts.add(current.toString());
        current.clear();
      } else {
        current.write(char);
      }
    }
    if (inBrackets) throw const FormatException('Unclosed [');
    parts.add(current.toString());
    return parts;
  }

  /// Port 0 asks the OS (or server) for a free port; only listening ports
  /// may use it.
  static int _port(String value, {bool allowZero = true}) {
    final port = int.tryParse(value);
    if (port == null || port > 65535 || port < (allowZero ? 0 : 1)) {
      throw FormatException('"$value" is not a port');
    }
    return port;
  }
}
