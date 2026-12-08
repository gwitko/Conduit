import 'dart:convert';
import 'dart:typed_data';

import 'package:conduit/core/app_failure.dart';
import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/domain/saved_key.dart';
import 'package:conduit/features/terminal/data/port_forwarder.dart';
import 'package:conduit/features/terminal/data/ssh_client_factory.dart';
import 'package:conduit/features/terminal/data/ssh_error_formatter.dart';
import 'package:conduit/features/terminal/domain/host_key_verifier.dart';
import 'package:conduit/features/terminal/domain/ssh_terminal_repository.dart';
import 'package:conduit/features/terminal/domain/ssh_terminal_session.dart';
import 'package:dartssh2/dartssh2.dart';

class DartSshTerminalRepository implements SshTerminalRepository {
  const DartSshTerminalRepository(
    this._hostKeyVerifier, {
    this.resolveBastionHost,
    this.resolveKey,
  });

  final HostKeyVerifier _hostKeyVerifier;
  final BastionHostResolver? resolveBastionHost;
  final SavedKeyResolver? resolveKey;
  SshClientFactory get _clientFactory => SshClientFactory(
    _hostKeyVerifier,
    resolveBastionHost: resolveBastionHost,
    resolveKey: resolveKey,
  );

  HostKeyVerifier get hostKeyVerifier => _hostKeyVerifier;

  @override
  Future<SshTerminalSession> connect(
    SavedHost host, {
    required int columns,
    required int rows,
    void Function(String banner)? onBanner,
  }) async {
    SSHClient? client;
    try {
      client = await _clientFactory.connect(host, onBanner: onBanner);

      final shell = await client.shell(
        pty: SSHPtyConfig(width: columns, height: rows),
      );

      final forwarder = host.portForwards.isEmpty
          ? null
          : await PortForwarder.start(client, host.portForwards);

      return DartSshTerminalSession(
        client: client,
        shell: shell,
        forwarder: forwarder,
      );
    } catch (error) {
      client?.close();
      throw AppFailure(
        AppLocalizationsHolder.current.terminalErrorConnectFailed(
          '${host.host}:${host.port}',
        ),
        describeSshConnectionError(error),
      );
    }
  }
}

class DartSshTerminalSession implements SshTerminalSession {
  DartSshTerminalSession({
    required this.client,
    required this.shell,
    this.forwarder,
  }) : stderr = _withReport(forwarder?.report, shell.stderr);

  final SSHClient client;
  final SSHSession shell;
  final PortForwarder? forwarder;
  bool _closed = false;

  @override
  Stream<List<int>> get stdout => shell.stdout;

  /// The shell's stderr, led by the port forward report (dimmed).
  @override
  final Stream<List<int>> stderr;

  static Stream<List<int>> _withReport(
    List<String>? report,
    Stream<List<int>> stream,
  ) async* {
    if (report != null && report.isNotEmpty) {
      final lines = report.map((line) => '\x1b[2mForward: $line\x1b[0m\r\n');
      yield utf8.encode(lines.join());
    }
    yield* stream;
  }

  @override
  Future<void> get done => shell.done;

  /// The server reports an exit status only when the remote shell exits.
  @override
  bool get exitedCleanly => !_closed && shell.exitCode != null;

  @override
  Future<void> send(List<int> data) async {
    if (_closed) {
      throw AppFailure(
        AppLocalizationsHolder.current.terminalErrorSessionClosed,
      );
    }

    shell.write(Uint8List.fromList(data));
  }

  @override
  void resize(int columns, int rows, int pixelWidth, int pixelHeight) {
    if (_closed) {
      return;
    }

    shell.resizeTerminal(columns, rows, pixelWidth, pixelHeight);
  }

  @override
  Future<void> close() async {
    if (_closed) {
      return;
    }

    _closed = true;
    await forwarder?.close();
    shell.close();
    client.close();
    await client.done;
  }
}
