import 'dart:async';
import 'dart:io';

import 'package:conduit/features/hosts/domain/port_forward.dart';
import 'package:dartssh2/dartssh2.dart';

/// Runs a machine's [PortForward]s over one SSH connection (#169).
class PortForwarder {
  PortForwarder._(this._client);

  final SSHClient _client;
  final _servers = <ServerSocket>[];
  final _remoteForwards = <SSHRemoteForward>[];
  final _dynamicForwards = <SSHDynamicForward>[];
  final _sockets = <Socket>{};
  bool _closed = false;

  /// One line per forward saying whether it started, for the terminal.
  final List<String> report = [];

  /// Starts every forward. A forward that fails (port in use, refused by the
  /// server) is reported and skipped; it never fails the session.
  static Future<PortForwarder> start(
    SSHClient client,
    List<PortForward> forwards,
  ) async {
    final forwarder = PortForwarder._(client);
    // A dropped connection frees the ports, so a reconnect can bind them.
    unawaited(client.done.whenComplete(forwarder.close));
    for (final forward in forwards) {
      try {
        final port = await forwarder._start(forward);
        forwarder.report.add('${_describe(forward, port)}  ok');
      } on Object catch (error) {
        forwarder.report.add(
          '${_describe(forward, forward.bindPort)}  failed: ${_reason(error)}',
        );
      }
    }
    return forwarder;
  }

  Future<int> _start(PortForward forward) async {
    switch (forward.type) {
      case PortForwardType.local:
        final server = await ServerSocket.bind(
          forward.effectiveBindHost,
          forward.bindPort,
        );
        _servers.add(server);
        server.listen((socket) => _openLocal(socket, forward));
        return server.port;
      case PortForwardType.remote:
        final remote = await _client.forwardRemote(
          host: forward.effectiveBindHost,
          port: forward.bindPort,
        );
        if (remote == null) {
          throw const _ForwardError('refused by the server');
        }
        _remoteForwards.add(remote);
        remote.connections.listen((channel) => _openRemote(channel, forward));
        return remote.port;
      case PortForwardType.dynamic:
        final proxy = await _client.forwardDynamic(
          bindHost: forward.effectiveBindHost,
          bindPort: forward.bindPort,
        );
        _dynamicForwards.add(proxy);
        return proxy.port;
    }
  }

  Future<void> _openLocal(Socket socket, PortForward forward) async {
    if (_closed) {
      socket.destroy();
      return;
    }
    try {
      final channel = await _client.forwardLocal(
        forward.targetHost,
        forward.targetPort,
      );
      _bridge(socket, channel);
    } on Object {
      socket.destroy();
    }
  }

  Future<void> _openRemote(
    SSHForwardChannel channel,
    PortForward forward,
  ) async {
    if (_closed) {
      channel.destroy();
      return;
    }
    try {
      final socket = await Socket.connect(
        forward.targetHost,
        forward.targetPort,
        timeout: const Duration(seconds: 10),
      );
      _bridge(socket, channel);
    } on Object {
      channel.destroy();
    }
  }

  void _bridge(Socket socket, SSHForwardChannel channel) {
    _sockets.add(socket);
    socket.setOption(SocketOption.tcpNoDelay, true);
    unawaited(
      socket.cast<List<int>>().pipe(channel.sink).catchError((Object _) {
        channel.destroy();
      }),
    );
    unawaited(
      channel.stream.cast<List<int>>().pipe(socket).catchError((Object _) {
        socket.destroy();
      }),
    );
    unawaited(
      channel.done.whenComplete(() {
        _sockets.remove(socket);
        socket.destroy();
      }),
    );
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    for (final socket in _sockets.toList()) {
      socket.destroy();
    }
    _sockets.clear();
    await Future.wait([
      for (final server in _servers) server.close(),
      for (final proxy in _dynamicForwards) proxy.close(),
    ]).catchError((Object _) => const <Object>[]);
    for (final remote in _remoteForwards) {
      // Cancel first and swallow errors: on a dropped connection the cancel
      // request can't be sent, and close() alone would leave that unhandled.
      // Afterwards close() finds nothing left to cancel.
      try {
        await _client
            .cancelForwardRemote(remote)
            .timeout(const Duration(seconds: 2));
      } on Object {
        // Connection already gone.
      }
      remote.close();
    }
  }

  static String _describe(PortForward forward, int port) {
    final bind = '${forward.effectiveBindHost}:$port';
    return switch (forward.type) {
      PortForwardType.local =>
        'L $bind -> ${forward.targetHost}:${forward.targetPort}',
      PortForwardType.remote =>
        'R server $bind -> ${forward.targetHost}:${forward.targetPort}',
      PortForwardType.dynamic => 'D SOCKS $bind',
    };
  }

  static String _reason(Object error) => switch (error) {
    _ForwardError(:final message) => message,
    // Dart's wording when this app already listens on the port.
    _ when '$error'.contains('shared flag') => 'port already in use',
    SocketException(:final osError?) => osError.message,
    SocketException(:final message) => message,
    _ => '$error',
  };
}

class _ForwardError implements Exception {
  const _ForwardError(this.message);

  final String message;
}
