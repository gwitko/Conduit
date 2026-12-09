import 'package:conduit/features/terminal/presentation/terminal_workspace_controller.dart';
import 'package:flutter/widgets.dart';

/// Keeps each session's focus report up to date: only the active tab of an
/// app in the foreground counts as focused.
class TerminalFocusReporter with WidgetsBindingObserver {
  TerminalFocusReporter(this._workspace);

  final TerminalWorkspaceController _workspace;
  bool _inForeground = true;
  bool _started = false;

  void start() {
    if (_started) return;
    _started = true;
    final state = WidgetsBinding.instance.lifecycleState;
    _inForeground = state == null || state == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    _workspace.addListener(_sync);
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (foreground == _inForeground) return;
    _inForeground = foreground;
    _sync();
  }

  void _sync() {
    final active = _workspace.activeSession;
    for (final session in _workspace.sessions) {
      session.setFocused(_inForeground && identical(session, active));
    }
  }

  void dispose() {
    if (!_started) return;
    WidgetsBinding.instance.removeObserver(this);
    _workspace.removeListener(_sync);
  }
}
