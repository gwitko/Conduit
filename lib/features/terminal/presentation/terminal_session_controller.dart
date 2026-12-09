import 'dart:async';
import 'dart:convert';

import 'package:conduit/core/app_failure.dart';
import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/theme/terminal_appearance.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/terminal/domain/network_connectivity.dart';
import 'package:conduit/features/terminal/domain/predictive_echo.dart';
import 'package:conduit/features/terminal/domain/predictive_terminal_session.dart';
import 'package:conduit/features/terminal/domain/roaming_terminal_session.dart';
import 'package:conduit/features/terminal/domain/security_key_interaction.dart';
import 'package:conduit/features/terminal/domain/ssh_terminal_repository.dart';
import 'package:conduit/features/terminal/domain/ssh_terminal_session.dart';
import 'package:conduit/features/terminal/domain/terminal_inline_image.dart';
import 'package:conduit/features/terminal/domain/terminal_notification.dart';
import 'package:conduit/features/terminal/domain/terminal_string_sequence_filter.dart';
import 'package:conduit/features/terminal/presentation/terminal_keyboard_controller.dart';
import 'package:conduit_vt/conduit_vt.dart';
import 'package:flutter/foundation.dart';

enum TerminalConnectionStatus {
  idle,
  connecting,
  connected,
  disconnected,
  failed,
}

class TerminalSessionController extends ChangeNotifier {
  TerminalSessionController({
    required this.host,
    required this.repository,
    this.connectivity,
    bool predictiveEchoEnabled = false,
    TerminalEnterSequence enterSequence = TerminalEnterSequence.cr,
    this.onShellExit,
  }) : keyboard = TerminalKeyboardController(defaultInputHandler),
       terminal = Terminal(maxLines: 10000) {
    _predictiveEchoEnabled = predictiveEchoEnabled;
    _enterSequence = enterSequence;
    _configureTerminal();
  }

  final SavedHost host;
  final SshTerminalRepository repository;
  final NetworkConnectivity? connectivity;

  /// Called when the shell exits on its own (not on a dropped connection).
  final VoidCallback? onShellExit;
  final TerminalKeyboardController keyboard;
  final Terminal terminal;
  final _outputFilter = TerminalStringSequenceFilter();
  final _predictiveEcho = PredictiveEcho();
  final _terminalPaintNotifier = ChangeNotifier();
  final Stopwatch _inputClock = Stopwatch()..start();
  final _inlineImages = StreamController<TerminalInlineImage>.broadcast();
  final _notifications = StreamController<TerminalNotification>.broadcast();

  TerminalConnectionStatus _status = TerminalConnectionStatus.idle;
  SshTerminalSession? _session;
  StreamSubscription<String>? _stdoutSubscription;
  StreamSubscription<String>? _stderrSubscription;
  StreamSubscription<void>? _doneSubscription;
  StreamSubscription<void>? _connectivitySubscription;
  StreamSubscription<int>? _echoAckSubscription;
  int _pixelWidth = 0;
  int _pixelHeight = 0;
  Timer? _resizeTimer;
  int _pendingColumns = 0;
  int _pendingRows = 0;
  bool _disconnecting = false;
  bool _disposed = false;
  bool _predictiveEchoEnabled = false;
  TerminalEnterSequence _enterSequence = TerminalEnterSequence.cr;
  int _connectionGeneration = 0;
  int? _lastIosEnterOutputMs;

  static const _iosDuplicateEnterWindow = Duration(milliseconds: 80);
  static const _gracefulMoshCloseTimeout = Duration(milliseconds: 1500);
  static const _tmuxDetachExitDelay = Duration(milliseconds: 150);
  static const _connectSnippetAfterTmuxDelay = Duration(milliseconds: 250);

  TerminalConnectionStatus get status => _status;
  String get title => host.name;
  bool get isConnected => _status == TerminalConnectionStatus.connected;
  bool get predictiveEchoEnabled => _predictiveEchoEnabled;
  TerminalEnterSequence get enterSequence => _enterSequence;
  Listenable get terminalPaintListenable => _terminalPaintNotifier;

  /// Images the remote program sent with the iTerm2 inline image sequence.
  Stream<TerminalInlineImage> get inlineImages => _inlineImages.stream;

  /// Notifications the remote program sent with `OSC 9` or `OSC 777`.
  Stream<TerminalNotification> get notifications => _notifications.stream;

  final _bannerLinks = StreamController<String>.broadcast();

  /// https links in the server's login banner, such as Tailscale SSH's
  /// sign-in page, which holds the login until it is visited (#152).
  Stream<String> get bannerLinks => _bannerLinks.stream;

  List<TerminalCellOverlay> get overlays {
    if (!_predictiveEchoEnabled) {
      return const <TerminalCellOverlay>[];
    }

    return [
      for (final prediction in _predictiveEcho.overlay)
        TerminalCellOverlay(
          row: prediction.row,
          column: prediction.column,
          text: prediction.character,
          opacity: prediction.erase ? 1 : 0.62,
          erase: prediction.erase,
        ),
    ];
  }

  set predictiveEchoEnabled(bool enabled) {
    if (_predictiveEchoEnabled == enabled) {
      return;
    }
    _predictiveEchoEnabled = enabled;
    if (!enabled) {
      _predictiveEcho.reset();
    }
    _notifyTerminalPaint();
    notifyListeners();
  }

  set enterSequence(TerminalEnterSequence sequence) {
    if (_enterSequence == sequence) {
      return;
    }
    _enterSequence = sequence;
    notifyListeners();
  }

  bool get shouldConnect =>
      !_disconnecting &&
      (_status == TerminalConnectionStatus.idle ||
          _status == TerminalConnectionStatus.disconnected ||
          _status == TerminalConnectionStatus.failed);

  Future<void> connect() async {
    if (_status == TerminalConnectionStatus.connecting ||
        _status == TerminalConnectionStatus.connected ||
        _disconnecting ||
        _disposed) {
      return;
    }

    final generation = ++_connectionGeneration;
    _outputFilter.reset();
    _predictiveEcho.reset();
    _status = TerminalConnectionStatus.connecting;
    terminal.write(
      host.isLocal
          ? '${AppLocalizationsHolder.current.terminalStarting(host.name)}\r\n'
          : '${AppLocalizationsHolder.current.terminalConnecting(host.endpoint)}\r\n',
    );
    notifyListeners();

    StreamSubscription<String>? securityKeySubscription;
    final banners = <String>[];
    void showBanner(String banner) {
      if (_disposed || generation != _connectionGeneration) return;
      final text = terminalBannerText(banner);
      if (text.isEmpty) return;
      banners.add(text);
      terminal.write(text);
      final link = terminalBannerLink(banner);
      if (link != null) _bannerLinks.add(link);
    }

    try {
      securityKeySubscription = SecurityKeyInteraction.instance.messages.listen(
        (message) => terminal.write('$message\r\n'),
      );
      final session = await repository.connect(
        host,
        columns: terminal.viewWidth,
        rows: terminal.viewHeight,
        onBanner: showBanner,
      );
      if (_disposed || generation != _connectionGeneration || _disconnecting) {
        unawaited(session.close());
        return;
      }
      _session = session;

      terminal.buffer.clear();
      terminal.buffer.setCursor(0, 0);
      // Keep the banner above the shell, as ssh does.
      banners.forEach(terminal.write);
      if (kDebugMode) {
        debugPrint(
          '[term ${host.name}] connect size -> '
          '${terminal.viewWidth}x${terminal.viewHeight}',
        );
      }
      session.resize(
        terminal.viewWidth,
        terminal.viewHeight,
        _pixelWidth,
        _pixelHeight,
      );

      _stdoutSubscription = session.stdout
          .cast<List<int>>()
          .transform(const Utf8Decoder(allowMalformed: true))
          .listen(
            (chunk) => _writeTerminalOutput(_outputFilter.process(chunk)),
            onError: _handleStreamError,
          );
      _stderrSubscription = session.stderr
          .cast<List<int>>()
          .transform(const Utf8Decoder(allowMalformed: true))
          .listen(_writeTerminalOutput, onError: _handleStreamError);
      _doneSubscription = session.done.asStream().listen((_) {
        if (_status == TerminalConnectionStatus.connected) {
          _status = TerminalConnectionStatus.disconnected;
          terminal.write(
            host.isLocal
                ? '\r\n${AppLocalizationsHolder.current.terminalShellExited}\r\n'
                : '\r\n${AppLocalizationsHolder.current.terminalConnectionClosed}\r\n',
          );
          notifyListeners();
          if (session.exitedCleanly) onShellExit?.call();
        }
      }, onError: _handleStreamError);

      if (session is RoamingTerminalSession) {
        _connectivitySubscription = connectivity?.onNetworkChanged.listen(
          (_) => _rehome(),
        );
      }
      if (session is PredictiveTerminalSession) {
        final predictiveSession = session as PredictiveTerminalSession;
        _predictiveEcho.updateSrtt(predictiveSession.smoothedRtt);
        _echoAckSubscription = predictiveSession.echoAcks.listen((int ackNum) {
          _predictiveEcho
            ..updateSrtt(predictiveSession.smoothedRtt)
            ..recordEchoAck(ackNum);
          _notifyTerminalPaint();
        }, onError: _handleStreamError);
      }

      _status = TerminalConnectionStatus.connected;
      notifyListeners();
      _startTmuxIfConfigured(session);
      _runConnectSnippetIfConfigured(session);
    } on AppFailure catch (failure) {
      if (_disposed || generation != _connectionGeneration) {
        return;
      }
      _fail(failure.toString());
    } catch (error) {
      if (_disposed || generation != _connectionGeneration) {
        return;
      }
      _fail(AppLocalizationsHolder.current.terminalConnectionFailed('$error'));
    } finally {
      await securityKeySubscription?.cancel();
    }
  }

  Future<void> disconnect() async {
    if (_disconnecting ||
        _status == TerminalConnectionStatus.disconnected ||
        _status == TerminalConnectionStatus.idle) {
      return;
    }
    _disconnecting = true;
    _connectionGeneration += 1;

    _resizeTimer?.cancel();
    _resizeTimer = null;
    await _stdoutSubscription?.cancel();
    await _stderrSubscription?.cancel();
    await _doneSubscription?.cancel();
    await _connectivitySubscription?.cancel();
    await _echoAckSubscription?.cancel();
    _stdoutSubscription = null;
    _stderrSubscription = null;
    _doneSubscription = null;
    _connectivitySubscription = null;
    _echoAckSubscription = null;
    _predictiveEcho.reset();

    final session = _session;
    _session = null;
    try {
      await _closeRemoteMoshSession(session);
      await session?.close();
    } finally {
      keyboard.clearModifiers();
      _status = TerminalConnectionStatus.disconnected;
      if (!_disposed) {
        terminal.write('\r\nDisconnected.\r\n');
        notifyListeners();
      }
      _disconnecting = false;
    }
  }

  void sendKey(TerminalKey key) {
    terminal.keyInput(key, ctrl: keyboard.ctrl, alt: keyboard.alt);
    keyboard.clearModifiers();
  }

  void sendText(String text) {
    terminal.textInput(text);
    keyboard.clearModifiers();
  }

  void sendControl(TerminalKey key) {
    terminal.keyInput(key, ctrl: true);
    keyboard.clearModifiers();
  }

  void paste(String text) {
    terminal.paste(text);
    keyboard.clearModifiers();
  }

  void _startTmuxIfConfigured(SshTerminalSession session) {
    final command = _buildTmuxCommand();
    if (command == null) {
      return;
    }
    unawaited(
      session.send(utf8.encode(command)).catchError(_handleStreamError),
    );
  }

  void _runConnectSnippetIfConfigured(SshTerminalSession session) {
    final snippetId = host.connectSnippetId;
    if (snippetId.isEmpty) {
      return;
    }
    final snippet = host.snippets
        .where((candidate) => candidate.id == snippetId)
        .firstOrNull;
    if (snippet == null) {
      return;
    }
    final text = snippet.submit
        ? '${snippet.text}${_enterSequence.value}'
        : snippet.text;
    if (text.isEmpty) {
      return;
    }
    final delay = host.startTmuxOnConnect
        ? _connectSnippetAfterTmuxDelay
        : Duration.zero;
    unawaited(_sendConnectSnippet(session, text, delay));
  }

  Future<void> _sendConnectSnippet(
    SshTerminalSession session,
    String text,
    Duration delay,
  ) async {
    try {
      await Future<void>.delayed(delay);
      if (_session != session ||
          _status != TerminalConnectionStatus.connected ||
          _disposed ||
          _disconnecting) {
        return;
      }
      await session.send(utf8.encode(text));
    } catch (error, stackTrace) {
      _handleStreamError(error, stackTrace);
    }
  }

  Future<void> _closeRemoteMoshSession(SshTerminalSession? session) async {
    if (session == null || !host.useMosh) {
      return;
    }
    try {
      if (host.startTmuxOnConnect) {
        await session.send(_tmuxDetachBytes());
        await Future<void>.delayed(_tmuxDetachExitDelay);
        await session.send(utf8.encode('exit\r'));
      } else {
        await session.send(const [0x04]);
      }
      await session.done.timeout(_gracefulMoshCloseTimeout);
    } catch (_) {
      // Fall back to the transport close below if the remote side ignores the
      // graceful exit sequence or the session is already gone.
    }
  }

  List<int> _tmuxDetachBytes() {
    final prefix = switch (host.tmuxPrefixKey) {
      TmuxPrefixKey.controlA => 0x01,
      TmuxPrefixKey.controlB => 0x02,
    };
    return [prefix, 0x64];
  }

  @visibleForTesting
  String? buildTmuxCommandForTesting() => _buildTmuxCommand();

  String? _buildTmuxCommand() {
    if (!host.startTmuxOnConnect) {
      return null;
    }
    final name = host.tmuxSessionName.trim();
    final sessionName = name.isEmpty ? defaultTmuxSessionName : name;
    final startDirectory = host.tmuxStartDirectory.trim();
    // tmux takes the directory itself; the others start where the shell is.
    // A leading ~ stays unquoted so the shell expands it.
    final cdTarget = startDirectory == '~'
        ? '~'
        : startDirectory.startsWith('~/')
        ? '~/${_shellQuote(startDirectory.substring(2))}'
        : _shellQuote(startDirectory);
    final cd = startDirectory.isEmpty ? '' : 'cd $cdTarget && ';
    final command = switch (host.sessionManager) {
      SessionManager.tmux =>
        'tmux new-session -A -s ${_shellQuote(sessionName)}'
            '${startDirectory.isEmpty ? '' : ' -c ${_shellQuote(startDirectory)}'}',
      SessionManager.zellij =>
        '${cd}zellij attach --create ${_shellQuote(sessionName)}',
      // Herdr has its own default session; name one only when asked to.
      SessionManager.herdr =>
        '${cd}herdr${name.isEmpty ? '' : ' --session ${_shellQuote(name)}'}',
    };
    return '$command${_enterSequence.value}';
  }

  static final _unquotedPath = RegExp(r'^[A-Za-z0-9_~./:=+-]+$');

  static String _shellQuote(String value) => _unquotedPath.hasMatch(value)
      ? value
      : "'${value.replaceAll("'", r"'\''")}'";

  void _configureTerminal() {
    terminal.inputHandler = keyboard;
    terminal.onResize = (columns, rows, pixelWidth, pixelHeight) {
      _pixelWidth = pixelWidth;
      _pixelHeight = pixelHeight;
      _pendingColumns = columns;
      _pendingRows = rows;
      _resizeTimer?.cancel();
      _resizeTimer = Timer(const Duration(milliseconds: 250), _flushResize);
    };
    terminal.onOutput = _sendTerminalOutput;
    terminal.onPrivateOSC = (code, args) {
      final image = TerminalInlineImage.tryParseOsc(code, args);
      if (image != null && !_disposed) _inlineImages.add(image);
      final notification = TerminalNotification.tryParseOsc(code, args);
      if (notification != null && !_disposed) {
        _notifications.add(notification);
      }
    };
  }

  bool? _focused;

  /// Tells a program that asked for focus reports (mode 1004), such as
  /// Codex, whether you are looking at this session. Codex only notifies
  /// once it knows you have looked away.
  void setFocused(bool focused) {
    if (_focused == focused) return;
    _focused = focused;
    final session = _session;
    if (session == null || !terminal.reportFocusMode) return;
    final report = focused ? '\x1b[I' : '\x1b[O';
    unawaited(session.send(utf8.encode(report)).catchError(_handleStreamError));
  }

  void _sendTerminalOutput(String data) {
    final normalized = _normalizeEnterOutput(data);
    if (_shouldSuppressDuplicateIosEnter(normalized)) {
      return;
    }

    final session = _session;
    if (session == null) {
      return;
    }

    final bytes = utf8.encode(normalized);
    if (_predictiveEchoEnabled && session is PredictiveTerminalSession) {
      final predictiveSession = session as PredictiveTerminalSession;
      try {
        final inputNum = predictiveSession.sendWithInputState(bytes);
        _predictiveEcho
          ..updateSrtt(predictiveSession.smoothedRtt)
          ..recordInput(
            normalized,
            inputNum: inputNum,
            cursorRow: terminal.absoluteCursorRow,
            cursorColumn: terminal.cursorColumn,
            viewWidth: terminal.viewWidth,
            altScreen: terminal.isUsingAltBuffer,
          );
        _notifyTerminalPaint();
      } catch (error, stackTrace) {
        _handleStreamError(error, stackTrace);
      }
      return;
    }

    unawaited(session.send(bytes).catchError(_handleStreamError));
  }

  bool _shouldSuppressDuplicateIosEnter(String data) {
    if (defaultTargetPlatform != TargetPlatform.iOS || !_isEnterOutput(data)) {
      if (data.isNotEmpty && !_isEnterOutput(data)) {
        _lastIosEnterOutputMs = null;
      }
      return false;
    }

    final now = _inputClock.elapsedMilliseconds;
    final last = _lastIosEnterOutputMs;
    _lastIosEnterOutputMs = now;

    return last != null &&
        now - last <= _iosDuplicateEnterWindow.inMilliseconds;
  }

  bool _isEnterOutput(String data) {
    return data == '\r' || data == '\n' || data == '\r\n';
  }

  String _normalizeEnterOutput(String data) {
    return _isEnterOutput(data) ? _enterSequence.value : data;
  }

  void _writeTerminalOutput(String data) {
    terminal.write(data);
    if (_predictiveEcho.hasPredictions) {
      _predictiveEcho.removeWhere(_isConfirmedPrediction);
      _notifyTerminalPaint();
    }
  }

  void _notifyTerminalPaint() {
    _terminalPaintNotifier.notifyListeners();
  }

  bool _isConfirmedPrediction(TerminalPrediction prediction) {
    if (prediction.erase) {
      return !_hasTerminalContentAt(prediction.row, prediction.column);
    }
    return _terminalCharacterAt(prediction.row, prediction.column) ==
            prediction.character ||
        _terminalCursorPassed(prediction.row, prediction.column);
  }

  bool _hasTerminalContentAt(int row, int column) {
    return _terminalCharacterAt(row, column) != null;
  }

  String? _terminalCharacterAt(int row, int column) {
    if (row < 0 || row >= terminal.buffer.lines.length) {
      return null;
    }
    final line = terminal.buffer.lines[row];
    if (column < 0 || column >= line.length) {
      return null;
    }
    final codePoint = line.getCodePoint(column);
    return codePoint == 0 ? null : String.fromCharCode(codePoint);
  }

  bool _terminalCursorPassed(int row, int column) {
    final cursorRow = terminal.absoluteCursorRow;
    if (row < cursorRow) {
      return true;
    }
    return row == cursorRow && column < terminal.cursorColumn;
  }

  void _rehome() {
    final session = _session;
    if (session is! RoamingTerminalSession ||
        _status != TerminalConnectionStatus.connected) {
      return;
    }
    final roaming = session as RoamingTerminalSession;
    unawaited(roaming.rehome().catchError(_handleStreamError));
  }

  void forceResize() {
    if (_session == null || _status != TerminalConnectionStatus.connected) {
      return;
    }
    _pendingColumns = terminal.viewWidth;
    _pendingRows = terminal.viewHeight;
    _resizeTimer?.cancel();
    _flushResize();
  }

  void _flushResize() {
    final session = _session;
    if (session == null) return;
    if (kDebugMode) {
      debugPrint(
        '[term ${host.name}] -> server ${_pendingColumns}x$_pendingRows',
      );
    }
    session.resize(_pendingColumns, _pendingRows, _pixelWidth, _pixelHeight);
  }

  void _handleStreamError(Object error, [StackTrace? stackTrace]) {
    if (_disposed || _status != TerminalConnectionStatus.connected) {
      return;
    }
    terminal.write('\r\n$error\r\n');
    _status = TerminalConnectionStatus.failed;
    notifyListeners();
  }

  void _fail(String message) {
    if (_disposed) {
      return;
    }
    _status = TerminalConnectionStatus.failed;
    terminal.write('\r\n$message\r\n');
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_inlineImages.close());
    unawaited(_notifications.close());
    unawaited(_bannerLinks.close());
    _connectionGeneration += 1;
    _resizeTimer?.cancel();
    unawaited(_stdoutSubscription?.cancel());
    unawaited(_stderrSubscription?.cancel());
    unawaited(_doneSubscription?.cancel());
    unawaited(_connectivitySubscription?.cancel());
    unawaited(_echoAckSubscription?.cancel());
    final session = _session;
    _session = null;
    if (session != null) {
      unawaited(session.close());
    }
    keyboard.dispose();
    _terminalPaintNotifier.dispose();
    super.dispose();
  }
}

/// A login banner as terminal text: control characters other than tabs and
/// line breaks removed (a banner must not drive the terminal), line breaks
/// as CRLF, ending in one. Empty when there is nothing to show.
@visibleForTesting
String terminalBannerText(String banner) {
  final lines = banner
      .replaceAll(RegExp(r'[\x00-\x08\x0b-\x1f\x7f-\x9f]'), '')
      .split('\n');
  while (lines.isNotEmpty && lines.last.trim().isEmpty) {
    lines.removeLast();
  }
  if (lines.isEmpty) return '';
  return '${lines.join('\r\n')}\r\n';
}

/// The first https link in [banner], without trailing punctuation.
@visibleForTesting
String? terminalBannerLink(String banner) {
  final match = RegExp(r'https://[^\s<>"\x27]+').firstMatch(banner);
  if (match == null) return null;
  return match.group(0)!.replaceFirst(RegExp(r'[.,;:!?)\]]+$'), '');
}
