import 'dart:io';

import 'package:conduit/features/hosts/domain/wake_on_lan.dart';

typedef WakeOnLanSender = Future<void> Function(WakeOnLanTarget target);

/// Broadcasts the magic packet a few times over UDP, as most WoL tools do,
/// since a single datagram is easily lost.
Future<void> sendWakeOnLan(WakeOnLanTarget target) async {
  final address =
      InternetAddress.tryParse(target.address) ??
      (await InternetAddress.lookup(
        target.address,
        type: InternetAddressType.IPv4,
      )).first;
  final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
  try {
    socket.broadcastEnabled = true;
    for (var i = 0; i < 3; i++) {
      socket.send(target.magicPacket, address, target.port);
    }
  } finally {
    socket.close();
  }
}
