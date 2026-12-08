import 'dart:async';
import 'dart:io';

import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/domain/wake_on_lan.dart';
import 'package:conduit/features/terminal/data/ssh_client_factory.dart';
import 'package:conduit/features/terminal/data/wake_on_lan_sender.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_doubles.dart';

void main() {
  group('WakeOnLanTarget.parse (#167)', () {
    test('accepts common MAC spellings', () {
      for (final mac in [
        'aa:bb:cc:dd:ee:ff',
        'AA-BB-CC-DD-EE-FF',
        'aabbccddeeff',
      ]) {
        final target = WakeOnLanTarget.parse(mac);
        expect(target.mac, [0xaa, 0xbb, 0xcc, 0xdd, 0xee, 0xff]);
        expect(target.address, '255.255.255.255');
        expect(target.port, 9);
      }
    });

    test('takes an optional broadcast address and port', () {
      final target = WakeOnLanTarget.parse('aa:bb:cc:dd:ee:ff 192.168.1.255:7');
      expect(target.address, '192.168.1.255');
      expect(target.port, 7);
      expect(
        WakeOnLanTarget.parse('aa:bb:cc:dd:ee:ff nas.lan').address,
        'nas.lan',
      );
    });

    test('rejects bad input', () {
      for (final bad in [
        'aa:bb:cc',
        'zz:bb:cc:dd:ee:ff',
        'aa:bb:cc:dd:ee:ff 1.2.3.4:99999',
        'aa:bb:cc:dd:ee:ff a b',
      ]) {
        expect(
          () => WakeOnLanTarget.parse(bad),
          throwsFormatException,
          reason: bad,
        );
      }
      expect(WakeOnLanTarget.tryParse(''), isNull);
    });

    test('builds the 102-byte magic packet', () {
      final packet = WakeOnLanTarget.parse('01:02:03:04:05:06').magicPacket;
      expect(packet, hasLength(102));
      expect(packet.sublist(0, 6), List.filled(6, 0xff));
      for (var i = 0; i < 16; i++) {
        expect(packet.sublist(6 + i * 6, 12 + i * 6), [1, 2, 3, 4, 5, 6]);
      }
    });
  });

  test('sends a real UDP magic packet', () async {
    final receiver = await RawDatagramSocket.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    addTearDown(receiver.close);
    final received = receiver
        .where((event) => event == RawSocketEvent.read)
        .map((_) => receiver.receive()!.data)
        .first;
    final target = WakeOnLanTarget.parse(
      'aa:bb:cc:dd:ee:ff 127.0.0.1:${receiver.port}',
    );
    await sendWakeOnLan(target);
    expect(
      await received.timeout(const Duration(seconds: 5)),
      target.magicPacket,
    );
  });

  test('wakes, then keeps trying until the machine is up', () async {
    // Reserve a port nothing listens on yet.
    final probe = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = probe.port;
    await probe.close();

    var wakes = 0;
    final factory = SshClientFactory(
      NoopVerifier(),
      wakeOnLanSender: (_) async => wakes++,
      wakeTimeout: const Duration(seconds: 20),
    );
    final host = SavedHost(
      id: 'id',
      name: 'Sleeper',
      host: '127.0.0.1',
      port: port,
      username: 'me',
      authMethod: SshAuthMethod.password,
      connectionTimeoutSeconds: 2,
      wakeOnLan: 'aa:bb:cc:dd:ee:ff',
    );

    // The "machine" boots three seconds after the wake.
    ServerSocket? server;
    final accepted = Completer<void>();
    unawaited(
      Future<void>.delayed(const Duration(seconds: 3), () async {
        server = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
        server!.listen((socket) {
          if (!accepted.isCompleted) accepted.complete();
          socket.destroy();
        });
      }),
    );
    addTearDown(() => server?.close());

    final client = await factory.connect(host);
    client.close();
    await accepted.future.timeout(const Duration(seconds: 5));
    expect(wakes, 1);
  });

  test('gives up after the wake timeout', () async {
    final probe = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = probe.port;
    await probe.close();
    var wakes = 0;
    final factory = SshClientFactory(
      NoopVerifier(),
      wakeOnLanSender: (_) async => wakes++,
      wakeTimeout: const Duration(seconds: 3),
    );
    final host = SavedHost(
      id: 'id',
      name: 'Dead',
      host: '127.0.0.1',
      port: port,
      username: 'me',
      authMethod: SshAuthMethod.password,
      wakeOnLan: 'aa:bb:cc:dd:ee:ff',
    );
    await expectLater(factory.connect(host), throwsA(isA<SocketException>()));
    expect(wakes, 1);
  });
}
