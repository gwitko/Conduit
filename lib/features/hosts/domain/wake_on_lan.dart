import 'dart:typed_data';

/// Where to send a Wake-on-LAN magic packet before connecting (#167).
class WakeOnLanTarget {
  const WakeOnLanTarget({
    required this.mac,
    this.address = '255.255.255.255',
    this.port = 9,
  });

  /// The six bytes of the machine's MAC address.
  final List<int> mac;

  /// Broadcast address of the machine's network.
  final String address;
  final int port;

  /// Parses `MAC [address[:port]]`, e.g. `aa:bb:cc:dd:ee:ff` or
  /// `aa-bb-cc-dd-ee-ff 192.168.1.255:7`. The MAC may use `:`, `-` or no
  /// separators. Throws [FormatException].
  factory WakeOnLanTarget.parse(String value) {
    final parts = value.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.length > 2 || parts.first.isEmpty) {
      throw const FormatException(
        'Use a MAC address, optionally followed by a broadcast address',
      );
    }
    final hex = parts.first.replaceAll(RegExp('[:-]'), '');
    if (!RegExp(r'^[0-9a-fA-F]{12}$').hasMatch(hex)) {
      throw FormatException('"${parts.first}" is not a MAC address');
    }
    final mac = [
      for (var i = 0; i < 12; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ];
    if (parts.length == 1) return WakeOnLanTarget(mac: mac);

    final target = parts[1];
    final colon = target.lastIndexOf(':');
    // An IPv4 address with a port; IPv6 has no broadcast.
    if (colon > 0 && !target.substring(0, colon).contains(':')) {
      final port = int.tryParse(target.substring(colon + 1));
      if (port == null || port < 1 || port > 65535) {
        throw FormatException('"${target.substring(colon + 1)}" is not a port');
      }
      return WakeOnLanTarget(
        mac: mac,
        address: target.substring(0, colon),
        port: port,
      );
    }
    return WakeOnLanTarget(mac: mac, address: target);
  }

  /// Returns null for an empty or invalid value.
  static WakeOnLanTarget? tryParse(String value) {
    if (value.trim().isEmpty) return null;
    try {
      return WakeOnLanTarget.parse(value);
    } on FormatException {
      return null;
    }
  }

  /// Six 0xFF bytes, then the MAC sixteen times.
  Uint8List get magicPacket {
    final packet = Uint8List(102)..fillRange(0, 6, 0xff);
    for (var i = 0; i < 16; i++) {
      packet.setAll(6 + i * 6, mac);
    }
    return packet;
  }
}
