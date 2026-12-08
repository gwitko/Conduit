import 'package:conduit/features/terminal/presentation/terminal_workspace_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_doubles.dart';

void main() {
  test('opening an open machine switches to its tab', () {
    final workspace = TerminalWorkspaceController(PendingTerminalRepository());
    addTearDown(workspace.closeAll);
    final host = buildHost('web');

    final first = workspace.open(host);
    workspace.open(buildHost('db'));
    final again = workspace.open(host);

    expect(again, same(first));
    expect(workspace.sessions, hasLength(2));
    expect(workspace.activeSession, same(first));
  });

  test('newTab opens another session to the same machine (#137)', () {
    final workspace = TerminalWorkspaceController(PendingTerminalRepository());
    addTearDown(workspace.closeAll);
    final host = buildHost('web');

    final first = workspace.open(host);
    final second = workspace.open(host, newTab: true);

    expect(second, isNot(same(first)));
    expect(workspace.sessions, [first, second]);
    expect(workspace.activeSession, same(second));
  });
}
