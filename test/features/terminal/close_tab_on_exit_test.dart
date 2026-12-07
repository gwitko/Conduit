import 'dart:async';

import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/terminal/domain/ssh_terminal_session.dart';
import 'package:conduit/features/terminal/presentation/terminal_workspace_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_doubles.dart';

class _EndingSession implements SshTerminalSession {
  _EndingSession({required this.exitedCleanly});

  final _done = Completer<void>();

  @override
  final bool exitedCleanly;

  void end() => _done.complete();

  @override
  Future<void> get done => _done.future;

  @override
  Stream<List<int>> get stdout => const Stream.empty();

  @override
  Stream<List<int>> get stderr => const Stream.empty();

  @override
  Future<void> send(List<int> data) async {}

  @override
  void resize(int columns, int rows, int pixelWidth, int pixelHeight) {}

  @override
  Future<void> close() async {}
}

const _host = SavedHost(
  id: 'box',
  name: 'Box',
  host: 'box.example.com',
  port: 22,
  username: 'me',
  authMethod: SshAuthMethod.password,
);

void main() {
  Future<TerminalWorkspaceController> runSession({
    required bool closeOnExit,
    required bool exitedCleanly,
  }) async {
    final session = _EndingSession(exitedCleanly: exitedCleanly);
    final workspace = TerminalWorkspaceController(
      ImmediateTerminalRepository(session),
    )..setCloseOnExit(closeOnExit);
    await workspace.open(_host).connect();
    expect(workspace.sessions, hasLength(1));
    session.end();
    await pumpEventQueue();
    return workspace;
  }

  test('closes the tab when the shell exits and the setting is on', () async {
    final workspace = await runSession(closeOnExit: true, exitedCleanly: true);
    expect(workspace.sessions, isEmpty);
  });

  test('keeps the tab when the connection drops (#134)', () async {
    final workspace = await runSession(closeOnExit: true, exitedCleanly: false);
    expect(workspace.sessions, hasLength(1));
  });

  test('keeps the tab when the setting is off', () async {
    final workspace = await runSession(closeOnExit: false, exitedCleanly: true);
    expect(workspace.sessions, hasLength(1));
  });
}
