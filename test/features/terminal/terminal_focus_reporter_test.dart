import 'dart:convert';

import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/terminal/presentation/terminal_focus_reporter.dart';
import 'package:conduit/features/terminal/presentation/terminal_workspace_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_doubles.dart';

SavedHost _host(String id) => SavedHost(
  id: id,
  name: id,
  host: '$id.example.com',
  port: 22,
  username: 'me',
  authMethod: SshAuthMethod.password,
);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  List<String> reports(TrackableTerminalSession session) => [
    for (final data in session.sent) utf8.decode(data),
  ];

  test(
    'reports focus out when the app leaves and in when it returns',
    () async {
      final remote = TrackableTerminalSession();
      final workspace = TerminalWorkspaceController(
        ImmediateTerminalRepository(remote),
      );
      final session = workspace.open(_host('a'));
      await session.connect();
      session.terminal.write('\x1b[?1004h');

      final reporter = TerminalFocusReporter(workspace)..start();
      addTearDown(reporter.dispose);
      remote.sent.clear();

      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(reports(remote), ['\x1b[O']);

      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(reports(remote), ['\x1b[O', '\x1b[I']);
    },
  );

  test('a tab you switch away from loses focus', () async {
    final first = TrackableTerminalSession();
    final workspace = TerminalWorkspaceController(
      ImmediateTerminalRepository(first),
    );
    final a = workspace.open(_host('a'));
    await a.connect();
    a.terminal.write('\x1b[?1004h');

    final reporter = TerminalFocusReporter(workspace)..start();
    addTearDown(reporter.dispose);
    first.sent.clear();

    workspace.open(_host('b'));
    expect(reports(first), ['\x1b[O']);

    workspace.activate(a);
    expect(reports(first), ['\x1b[O', '\x1b[I']);
  });

  test('sends nothing to a program that did not ask for focus', () async {
    final remote = TrackableTerminalSession();
    final workspace = TerminalWorkspaceController(
      ImmediateTerminalRepository(remote),
    );
    await workspace.open(_host('a')).connect();

    final reporter = TerminalFocusReporter(workspace)..start();
    addTearDown(reporter.dispose);

    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(remote.sent, isEmpty);
  });
}
