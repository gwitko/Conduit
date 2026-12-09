import 'dart:async';

import 'package:conduit/core/theme/app_palette.dart';
import 'package:conduit/core/theme/terminal_appearance.dart';
import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/presentation/hosts_controller.dart';
import 'package:conduit/features/terminal/domain/terminal_notification.dart';
import 'package:conduit/features/terminal/presentation/terminal_session_controller.dart';
import 'package:conduit/features/terminal/presentation/terminal_widget_screen.dart';
import 'package:conduit/features/terminal/presentation/terminal_workspace_controller.dart';
import 'package:conduit_vt/conduit_vt.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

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
    this.bellCooldown = const Duration(seconds: 30),
  });

  /// Window in which [busyChanges] screen changes mark the session working.
  final Duration busyWindow;
  final int busyChanges;

  /// How long a working session must stay unchanged to count as waiting.
  final Duration quietAfter;

  /// Bells closer together than this notify once (a bell loop, `yes \a`).
  final Duration bellCooldown;

  final List<DateTime> _changes = [];
  int? _lastHash;
  DateTime? _lastChange;
  bool _working = false;
  bool _waiting = false;
  DateTime? _lastBell;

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

  /// A bell means the session wants attention now, for example
  /// `long-task; printf '\a'` (#130), even when it printed nothing while
  /// it ran. Returns false for bells within [bellCooldown] of the last.
  bool bell(DateTime now) {
    final last = _lastBell;
    _lastBell = now;
    if (last != null && now.difference(last) < bellCooldown) return false;
    _working = false;
    _waiting = true;
    _changes.clear();
    return true;
  }

  /// The session sent its own notification (`OSC 9` or `OSC 777`). It
  /// always shows, and a bell right after it, as agents often send both,
  /// does not replace it with a generic one.
  void notified(DateTime now) {
    _lastBell = now;
    _working = false;
    _waiting = true;
    _changes.clear();
  }
}

/// Feeds the Android home-screen terminal widget and the "waiting"
/// notifications, and receives taps on them.
class TerminalHomeWidget extends ChangeNotifier with WidgetsBindingObserver {
  TerminalHomeWidget(
    this._workspace,
    this._theme,
    this._hosts, [
    this._channel = const MethodChannel(channelName),
  ]);

  static const String channelName = 'conduit/terminal_widget';
  static const _tick = Duration(seconds: 1);

  final TerminalWorkspaceController _workspace;
  final ThemeController _theme;
  final HostsController _hosts;
  String? _lastHosts;
  TerminalWidgetScreen? _screen;
  final MethodChannel _channel;
  final Map<TerminalSessionController, TerminalActivityTracker> _trackers = {};
  final Map<TerminalSessionController, StreamSubscription<TerminalNotification>>
  _notificationSubscriptions = {};
  final List<String> _pendingOpens = [];
  Timer? _timer;
  bool _started = false;
  bool _inForeground = true;
  String? _lastPushed;

  bool get hasPendingOpen => _pendingOpens.isNotEmpty;

  bool _canPinShortcut = false;

  /// Whether the launcher can pin a shortcut to one machine (#163).
  bool get canPinShortcut => _canPinShortcut;

  /// Asks the launcher to pin a home screen shortcut that opens [host].
  /// Returns false when the launcher refused or can't.
  Future<bool> pinShortcut(SavedHost host) async {
    try {
      return await _channel.invokeMethod<bool>('pinShortcut', {
            'hostId': host.id,
            'name': host.name,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Removes and returns the host id of the oldest widget or notification tap.
  String? takePendingOpen() =>
      _pendingOpens.isEmpty ? null : _pendingOpens.removeAt(0);

  Future<void> start() async {
    if (_started || defaultTargetPlatform != TargetPlatform.android) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    _channel.setMethodCallHandler(_handleCall);
    _workspace.addListener(_syncSessions);
    _hosts.addListener(_pushHosts);
    _syncSessions();
    _pushHosts();
    _timer = Timer.periodic(_tick, (_) => _sampleAll());
    try {
      _canPinShortcut =
          await _channel.invokeMethod<bool>('canPinShortcut') ?? false;
      final opens =
          await _channel.invokeListMethod<String>('takePendingOpens') ??
          const <String>[];
      opens.forEach(_enqueueOpen);
      notifyListeners();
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
      if (gone) {
        _invoke('cancelWaiting', {'hostId': session.host.id});
        unawaited(_notificationSubscriptions.remove(session)?.cancel());
      }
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
        if (!_inForeground && tracker.bell(DateTime.now())) {
          _notifyWaiting(session);
        }
      };
      _notificationSubscriptions[session] = session.notifications.listen((
        notification,
      ) {
        if (_inForeground) return;
        tracker.notified(DateTime.now());
        _notifyWaiting(session, notification);
      });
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

  void _notifyWaiting(
    TerminalSessionController session, [
    TerminalNotification? notification,
  ]) {
    final lines = visibleLines(session.terminal);
    _invoke('notifyWaiting', {
      'hostId': session.host.id,
      'title': session.title,
      'line': lines
          .lastWhere((line) => line.trim().isNotEmpty, orElse: () => '')
          .trim(),
      if (notification != null) 'message': notification.body,
      if (notification?.title != null) 'heading': notification!.title,
    });
  }

  /// Sends the active session's screen to the widget when it has changed.
  void _push() {
    if (!_started) return;
    final theme = _terminalTheme();
    var screen = _screen;
    if (screen == null || !identical(screen.theme, theme)) {
      screen = _screen = TerminalWidgetScreen(theme);
    }
    // Every open session, so each widget can show the host it is bound to.
    final seen = <String>{};
    final sessions = <Map<String, Object?>>[];
    for (final session in _workspace.sessions) {
      if (!seen.add(session.host.id)) continue;
      sessions.add({
        'hostId': session.host.id,
        'cols': session.terminal.viewWidth,
        'lines': screen.encode(session.terminal),
      });
    }
    final frame = <String, Object?>{
      'active': _workspace.activeSession?.host.id,
      'bg': theme.background.toARGB32(),
      'fg': theme.foreground.toARGB32(),
      'font': _fontName(),
      'sessions': sessions,
    };
    final key = frame.toString();
    if (key == _lastPushed) return;
    _lastPushed = key;
    _invoke('update', frame);
  }

  /// Hands the saved hosts' ids and names to the widget's host picker.
  void _pushHosts() {
    if (!_started) return;
    final hosts = [
      for (final host in _hosts.hosts) {'id': host.id, 'name': host.name},
    ];
    final key = hosts.toString();
    if (key == _lastHosts) return;
    _lastHosts = key;
    _invoke('setHosts', hosts);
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
    for (final subscription in _notificationSubscriptions.values) {
      unawaited(subscription.cancel());
    }
    _notificationSubscriptions.clear();
    if (_started) {
      WidgetsBinding.instance.removeObserver(this);
      _workspace.removeListener(_syncSessions);
      _hosts.removeListener(_pushHosts);
    }
    super.dispose();
  }
}
