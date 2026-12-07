import 'dart:async';

import 'package:conduit/core/theme/app_palette.dart';
import 'package:conduit/core/theme/terminal_appearance.dart';
import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/features/terminal/presentation/terminal_session_controller.dart';
import 'package:conduit/features/terminal/presentation/terminal_widget_screen.dart';
import 'package:conduit/features/terminal/presentation/terminal_workspace_controller.dart';
import 'package:conduit_vt/conduit_vt.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Activity of a session as the home-screen widget shows it.
enum TerminalWidgetState {
  none,
  connecting,
  working,
  waiting,
  idle,
  disconnected,
}

/// Tracks whether a session's screen is busy or has gone quiet.
///
/// Only changes seen while Conduit is in the background count, so typing in
/// the app never makes a session look "working" once you leave it.
@visibleForTesting
class TerminalActivityTracker {
  TerminalActivityTracker({
    this.busyWindow = const Duration(seconds: 10),
    this.busyChanges = 3,
    this.quietAfter = const Duration(seconds: 15),
  });

  /// Window in which [busyChanges] screen changes mark the session working.
  final Duration busyWindow;
  final int busyChanges;

  /// How long a working session must stay unchanged to count as waiting.
  final Duration quietAfter;

  final List<DateTime> _changes = [];
  int? _lastHash;
  DateTime? _lastChange;
  bool _working = false;
  bool _waiting = false;

  bool get working => _working;
  bool get waiting => _waiting;

  /// Forgets past activity, for example when the app comes to the front.
  void reset(int screenHash) {
    _changes.clear();
    _lastHash = screenHash;
    _lastChange = null;
    _working = false;
    _waiting = false;
  }

  /// Records one sample. Returns true when the session has just gone from
  /// working to waiting.
  bool sample(int screenHash, DateTime now) {
    if (_lastHash != null && screenHash != _lastHash) {
      _changes.add(now);
      _lastChange = now;
    }
    _lastHash = screenHash;
    _changes.removeWhere((time) => now.difference(time) > busyWindow);

    if (_changes.length >= busyChanges) {
      _working = true;
      _waiting = false;
    }
    if (_working &&
        _lastChange != null &&
        now.difference(_lastChange!) >= quietAfter) {
      _working = false;
      _waiting = true;
      return true;
    }
    return false;
  }

  /// A bell from a working session means it wants attention now.
  bool bell() {
    if (!_working) return false;
    _working = false;
    _waiting = true;
    _changes.clear();
    return true;
  }
}

/// Feeds the Android home-screen terminal widget and the "waiting"
/// notifications, and receives taps on them.
class TerminalHomeWidget extends ChangeNotifier with WidgetsBindingObserver {
  TerminalHomeWidget(
    this._workspace,
    this._theme, [
    this._channel = const MethodChannel(channelName),
  ]);

  static const String channelName = 'conduit/terminal_widget';
  static const _tick = Duration(seconds: 1);

  final TerminalWorkspaceController _workspace;
  final ThemeController _theme;
  TerminalWidgetScreen? _screen;
  final MethodChannel _channel;
  final Map<TerminalSessionController, TerminalActivityTracker> _trackers = {};
  final List<String> _pendingOpens = [];
  Timer? _timer;
  bool _started = false;
  bool _inForeground = true;
  String? _lastPushed;

  bool get hasPendingOpen => _pendingOpens.isNotEmpty;

  /// Removes and returns the host id of the oldest widget or notification tap.
  String? takePendingOpen() =>
      _pendingOpens.isEmpty ? null : _pendingOpens.removeAt(0);

  Future<void> start() async {
    if (_started || defaultTargetPlatform != TargetPlatform.android) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    _channel.setMethodCallHandler(_handleCall);
    _workspace.addListener(_syncSessions);
    _syncSessions();
    _timer = Timer.periodic(_tick, (_) => _sampleAll());
    try {
      final opens =
          await _channel.invokeListMethod<String>('takePendingOpens') ??
          const <String>[];
      opens.forEach(_enqueueOpen);
    } on MissingPluginException {
      // Not running on Android.
    } on PlatformException {
      // A failed hand-off must not stop the app from starting.
    }
    _push();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (foreground == _inForeground) return;
    _inForeground = foreground;
    if (foreground) {
      // You are looking at the sessions now: drop the notifications and
      // start counting activity afresh next time you leave.
      for (final entry in _trackers.entries) {
        entry.value.reset(_screenHash(entry.key.terminal));
        _invoke('cancelWaiting', {'hostId': entry.key.host.id});
      }
    } else {
      for (final entry in _trackers.entries) {
        entry.value.reset(_screenHash(entry.key.terminal));
      }
    }
    _push();
  }

  Future<Object?> _handleCall(MethodCall call) async {
    if (call.method == 'open' && call.arguments is String) {
      _enqueueOpen(call.arguments as String);
    }
    return null;
  }

  void _enqueueOpen(String hostId) {
    _pendingOpens.add(hostId);
    notifyListeners();
  }

  void _syncSessions() {
    final sessions = _workspace.sessions.toSet();
    _trackers.removeWhere((session, _) {
      final gone = !sessions.contains(session);
      if (gone) _invoke('cancelWaiting', {'hostId': session.host.id});
      return gone;
    });
    for (final session in sessions) {
      if (_trackers.containsKey(session)) continue;
      final tracker = TerminalActivityTracker()
        ..reset(_screenHash(session.terminal));
      _trackers[session] = tracker;
      final previousBell = session.terminal.onBell;
      session.terminal.onBell = () {
        previousBell?.call();
        if (!_inForeground && tracker.bell()) _notifyWaiting(session);
      };
    }
    _push();
  }

  void _sampleAll() {
    if (!_inForeground) {
      final now = DateTime.now();
      for (final entry in _trackers.entries) {
        final session = entry.key;
        if (!session.isConnected) continue;
        if (entry.value.sample(_screenHash(session.terminal), now)) {
          _notifyWaiting(session);
        }
      }
    }
    _push();
  }

  void _notifyWaiting(TerminalSessionController session) {
    final lines = visibleLines(session.terminal);
    _invoke('notifyWaiting', {
      'hostId': session.host.id,
      'title': session.title,
      'line': lines
          .lastWhere((line) => line.trim().isNotEmpty, orElse: () => '')
          .trim(),
    });
  }

  /// Sends the active session's screen to the widget when it has changed.
  void _push() {
    if (!_started) return;
    final session = _workspace.activeSession;
    final theme = _terminalTheme();
    final Map<String, Object?> snapshot;
    if (session == null) {
      snapshot = {
        'hostId': null,
        'title': 'Conduit',
        'state': TerminalWidgetState.none.name,
        'font': _fontName(),
        'bg': theme.background.toARGB32(),
        'fg': theme.foreground.toARGB32(),
        'accent': _theme.palette.accent.toARGB32(),
        'lines': const <String>[],
      };
    } else {
      var screen = _screen;
      if (screen == null || !identical(screen.theme, theme)) {
        screen = _screen = TerminalWidgetScreen(theme);
      }
      snapshot = {
        'hostId': session.host.id,
        'title': session.title,
        'state': _stateOf(session).name,
        'cols': session.terminal.viewWidth,
        'bg': theme.background.toARGB32(),
        'fg': theme.foreground.toARGB32(),
        'accent': _theme.palette.accent.toARGB32(),
        'font': _fontName(),
        'lines': screen.encode(session.terminal),
      };
    }
    final key = snapshot.toString();
    if (key == _lastPushed) return;
    _lastPushed = key;
    _invoke('update', snapshot);
  }

  String _fontName() =>
      _theme.terminalFont == TerminalFontOption.atkynsonNerdFont
      ? 'nerd'
      : 'mono';

  /// The terminal colours the app itself would use right now.
  TerminalTheme _terminalTheme() {
    final brightness = switch (_theme.themeMode) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness,
    };
    return _theme.palette.terminalThemeFor(brightness);
  }

  TerminalWidgetState _stateOf(TerminalSessionController session) {
    switch (session.status) {
      case TerminalConnectionStatus.idle:
      case TerminalConnectionStatus.connecting:
        return TerminalWidgetState.connecting;
      case TerminalConnectionStatus.disconnected:
      case TerminalConnectionStatus.failed:
        return TerminalWidgetState.disconnected;
      case TerminalConnectionStatus.connected:
        final tracker = _trackers[session];
        if (tracker?.working ?? false) return TerminalWidgetState.working;
        if (tracker?.waiting ?? false) return TerminalWidgetState.waiting;
        return TerminalWidgetState.idle;
    }
  }

  void _invoke(String method, Object? arguments) {
    unawaited(
      _channel.invokeMethod<void>(method, arguments).catchError((Object _) {}),
    );
  }

  /// Hash of the screen without its bottom row, where tmux and similar tools
  /// draw a status bar whose clock would otherwise look like activity.
  static int _screenHash(Terminal terminal) {
    final lines = visibleLines(terminal, trimTrailingBlank: false);
    if (lines.isNotEmpty) lines.removeLast();
    return Object.hashAll(lines);
  }

  /// The rows currently on screen, without trailing blank rows.
  @visibleForTesting
  static List<String> visibleLines(
    Terminal terminal, {
    bool trimTrailingBlank = true,
  }) {
    final buffer = terminal.buffer;
    final start = (buffer.height - terminal.viewHeight).clamp(0, buffer.height);
    final lines = <String>[
      for (var i = start; i < buffer.height; i++)
        buffer.lines[i].getText().replaceAll('\u0000', ' ').trimRight(),
    ];
    if (trimTrailingBlank) {
      while (lines.isNotEmpty && lines.last.isEmpty) {
        lines.removeLast();
      }
    }
    return lines;
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_started) {
      WidgetsBinding.instance.removeObserver(this);
      _workspace.removeListener(_syncSessions);
    }
    super.dispose();
  }
}
