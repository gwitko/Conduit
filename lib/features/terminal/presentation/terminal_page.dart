import 'dart:async';

import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/conduit_brand.dart';
import 'package:conduit/core/presentation/key_rows_editor.dart';
import 'package:conduit/core/presentation/open_url.dart';
import 'package:conduit/core/presentation/system_navigation_insets.dart';
import 'package:conduit/core/presentation/voice_input.dart';
import 'package:conduit/core/theme/app_palette.dart';
import 'package:conduit/core/theme/terminal_appearance.dart';
import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/features/sftp/domain/sftp_repository.dart';
import 'package:conduit/features/sftp/domain/upload_manifest.dart';
import 'package:conduit/features/sftp/presentation/sftp_browser_controller.dart'
    show SftpUploadFile;
import 'package:conduit/features/terminal/domain/security_key_interaction.dart';
import 'package:conduit/features/terminal/domain/ssh_password_interaction.dart';
import 'package:conduit/features/terminal/domain/terminal_inline_image.dart';
import 'package:conduit/features/terminal/presentation/security_key_picker_dialog.dart';
import 'package:conduit/features/terminal/presentation/security_key_pin_dialog.dart';
import 'package:conduit/features/terminal/presentation/ssh_password_dialog.dart';
import 'package:conduit/features/terminal/presentation/terminal_keyboard_bar.dart';
import 'package:conduit/features/terminal/presentation/terminal_session_controller.dart';
import 'package:conduit/features/terminal/presentation/terminal_upload_controller.dart';
import 'package:conduit/features/terminal/presentation/terminal_workspace_controller.dart';
import 'package:conduit/features/terminal/presentation/widgets/empty_terminal_state.dart';
import 'package:conduit/features/terminal/presentation/widgets/inline_image_viewer.dart';
import 'package:conduit/features/terminal/presentation/widgets/session_tabs.dart';
import 'package:conduit/features/terminal/presentation/widgets/terminal_header.dart';
import 'package:conduit/features/terminal/presentation/widgets/terminal_surface.dart';
import 'package:conduit/features/terminal/presentation/widgets/terminal_upload_sheet.dart';
import 'package:conduit_vt/conduit_vt.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Picks local files for upload; injectable so tests can avoid the native
/// file picker. Returns null when the user cancels.
typedef TerminalUploadFilePicker = Future<List<SftpUploadFile>?> Function();

class TerminalPage extends StatefulWidget {
  const TerminalPage({
    required this.workspace,
    required this.themeController,
    required this.sftpRepository,
    required this.uploadManifestRepository,
    this.uploadFilePicker,
    super.key,
  });

  final TerminalWorkspaceController workspace;
  final ThemeController themeController;
  final SftpRepository sftpRepository;
  final UploadManifestRepository uploadManifestRepository;
  final TerminalUploadFilePicker? uploadFilePicker;

  @override
  State<TerminalPage> createState() => _TerminalPageState();
}

class _TerminalPageState extends State<TerminalPage> {
  final _focusNode = FocusNode();
  TerminalSessionController? _focusedSession;
  StreamSubscription<TerminalInlineImage>? _imageSubscription;
  StreamSubscription<String>? _bannerLinkSubscription;

  /// The image in the open inline image viewer, or null when it is closed.
  ValueNotifier<TerminalInlineImage>? _viewerImage;
  bool _fullscreen = false;
  bool _tmuxScrollMode = false;
  bool _composeMode = false;
  // Compose recall: recently SENT lines (deduped, oldest first, capped) so a
  // line sent into a mode that discarded it can be recalled; plus the current
  // UNSENT draft, preserved across close so closing compose can't lose it.
  static const int _composeHistoryLimit = 20;
  final List<String> _composeHistory = <String>[];
  String _composeDraft = '';
  final _composeBarKey = GlobalKey<_ComposeInputBarState>();

  /// The key-row voice key: dictates into compose, opening it with the
  /// text as a draft when it is closed, so nothing is sent unreviewed.
  Future<void> _dictateFromKeyRow() async {
    if (!await VoiceInput.available()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.terminalVoiceUnavailable)),
        );
      return;
    }
    final text = await VoiceInput.listen();
    if (text == null || !mounted) return;
    final bar = _composeBarKey.currentState;
    if (_composeMode && bar != null) {
      bar.insertDictation(text);
      return;
    }
    setState(() {
      _composeDraft = _composeDraft.isEmpty ? text : '$_composeDraft $text';
      _composeMode = true;
    });
  }

  @override
  void initState() {
    super.initState();
    unawaited(WakelockPlus.enable());
    SecurityKeyInteraction.instance.registerPinPrompt(_promptSecurityKeyPin);
    SshPasswordInteraction.instance.registerPrompt(_promptSshPassword);
    SecurityKeyInteraction.instance.registerSelectionPrompt(
      _promptSecurityKeySelection,
    );
    widget.workspace.addListener(_handleWorkspaceChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusedSession = widget.workspace.activeSession;
      _watchInlineImages(_focusedSession);
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    unawaited(WakelockPlus.disable());
    _setSystemUiFullscreen(false);
    SecurityKeyInteraction.instance.unregisterPinPrompt(_promptSecurityKeyPin);
    SshPasswordInteraction.instance.unregisterPrompt(_promptSshPassword);
    SecurityKeyInteraction.instance.unregisterSelectionPrompt(
      _promptSecurityKeySelection,
    );
    widget.workspace.removeListener(_handleWorkspaceChanged);
    unawaited(_imageSubscription?.cancel());
    unawaited(_bannerLinkSubscription?.cancel());
    _focusNode.dispose();
    super.dispose();
  }

  Future<String?> _promptSshPassword(SshPasswordPromptRequest request) {
    if (!mounted) {
      return Future<String?>.value();
    }
    return showSshPasswordDialog(context, request);
  }

  Future<String?> _promptSecurityKeyPin(SecurityKeyPinRequest request) {
    if (!mounted) {
      return Future<String?>.value();
    }
    return showSecurityKeyPinDialog(context, request);
  }

  Future<int?> _promptSecurityKeySelection(
    SecurityKeySelectionRequest request,
  ) {
    if (!mounted) {
      return Future<int?>.value();
    }
    return showSecurityKeyPickerDialog(context, request);
  }

  void _handleWorkspaceChanged() {
    final active = widget.workspace.activeSession;
    if (active == null && _focusedSession != null) {
      // The last tab closed by itself (its shell exited): go back to the
      // machine list, as closing it by hand does.
      _focusedSession = null;
      _watchInlineImages(null);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || widget.workspace.hasSessions) return;
        if (ModalRoute.of(context)?.isCurrent ?? false) {
          Navigator.of(context).pop();
        }
      });
      return;
    }
    if (active == null || active == _focusedSession) return;
    _focusedSession = active;
    _watchInlineImages(active);
    if (_tmuxScrollMode) {
      setState(() => _tmuxScrollMode = false);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  /// Shows images the active session receives (#170).
  void _watchInlineImages(TerminalSessionController? session) {
    unawaited(_imageSubscription?.cancel());
    _imageSubscription = session?.inlineImages.listen(_showInlineImage);
    unawaited(_bannerLinkSubscription?.cancel());
    _bannerLinkSubscription = session?.bannerLinks.listen(
      (link) => _offerBannerLink(session.host.name, link),
    );
  }

  /// Offers the link in a login banner, e.g. Tailscale SSH's sign-in page,
  /// which the server waits on before letting the login finish (#152).
  void _offerBannerLink(String host, String link) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.terminalBannerLink(host)),
          duration: const Duration(minutes: 5),
          showCloseIcon: true,
          action: SnackBarAction(
            label: context.l10n.actionOpen,
            onPressed: () async {
              final opened = await openOrCopyUrl(link);
              if (!opened && mounted) {
                ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                  SnackBar(content: Text(context.l10n.terminalLinkCopied)),
                );
              }
            },
          ),
        ),
      );
  }

  void _showInlineImage(TerminalInlineImage image) {
    final open = _viewerImage;
    if (open != null) {
      open.value = image;
      return;
    }
    // Don't cover another dialog or sheet.
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final current = ValueNotifier(image);
    _viewerImage = current;
    unawaited(
      showInlineImageViewer(context, current).whenComplete(() {
        _viewerImage = null;
        current.dispose();
        if (mounted) _focusNode.requestFocus();
      }),
    );
  }

  void _toggleFullscreen() {
    setState(() => _fullscreen = !_fullscreen);
    _setSystemUiFullscreen(_fullscreen);
  }

  Future<List<SftpUploadFile>?> _pickUploadFiles() async {
    final custom = widget.uploadFilePicker;
    if (custom != null) {
      return custom();
    }
    final FilePickerResult? result = await FilePicker.pickFiles(
      allowMultiple: true,
      withReadStream: true,
    );
    if (result == null || result.files.isEmpty) {
      return null;
    }
    final files = <SftpUploadFile>[];
    for (final file in result.files) {
      final readStream = file.readStream;
      final path = file.path;
      if (readStream == null && path == null) {
        continue;
      }
      files.add(
        readStream == null
            ? SftpUploadFile.local(
                localPath: path!,
                name: file.name,
                size: file.size,
              )
            : SftpUploadFile(
                source: () => readStream,
                name: file.name,
                size: file.size,
              ),
      );
    }
    return files;
  }

  Future<void> _openUploadFlow(TerminalSessionController session) async {
    if (session.host.isLocal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Uploads need an SSH machine; the local shell has '
            'no SFTP endpoint.',
          ),
        ),
      );
      return;
    }
    final List<SftpUploadFile>? files;
    try {
      files = await _pickUploadFiles();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.terminalUploadReadFailed)),
        );
      }
      return;
    }
    if (files == null || files.isEmpty || !mounted) {
      return;
    }
    final controller = TerminalUploadController(
      host: session.host,
      repository: widget.sftpRepository,
      manifest: widget.uploadManifestRepository,
    );
    controller.prepare(files);
    await showTerminalUploadSheet(
      context: context,
      controller: controller,
      // Insert without submitting so the user can add text around the paths.
      onInsert: session.sendText,
    );
    controller.dispose();
    _focusNode.requestFocus();
  }

  void _setSystemUiFullscreen(bool fullscreen) {
    SystemChrome.setEnabledSystemUIMode(
      fullscreen ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.themeController,
      builder: (context, _) {
        final palette = widget.themeController.palette;
        return Scaffold(
          body: ListenableBuilder(
            listenable: widget.workspace,
            builder: (context, _) {
              final activeSession = widget.workspace.activeSession;
              final brightness = Theme.of(context).brightness;
              if (activeSession == null) {
                return ConduitBackdrop(
                  palette: palette,
                  child: SafeArea(
                    bottom: shouldApplyBottomSafeArea(context),
                    child: EmptyTerminalState(
                      onBack: () => Navigator.of(context).pop(),
                    ),
                  ),
                );
              }

              final landscape =
                  MediaQuery.orientationOf(context) == Orientation.landscape;
              final gestureNavigation = usesAndroidGestureNavigation(context);
              // Fullscreen uses every pixel, except that on iOS the text must
              // stay clear of the notch or Dynamic Island in landscape.
              final ios = Theme.of(context).platform == TargetPlatform.iOS;
              final sides =
                  (!_fullscreen || ios) && (!landscape || !gestureNavigation);
              return SafeArea(
                top: !_fullscreen,
                bottom: shouldApplyBottomSafeArea(context),
                left: sides,
                right: sides,
                child: Column(
                  children: [
                    if (!_fullscreen) ...[
                      TerminalHeader(
                        session: activeSession,
                        palette: palette,
                        brightness: brightness,
                        onBack: () => Navigator.of(context).pop(),
                        tabs: SessionTabs(
                          workspace: widget.workspace,
                          activeSession: activeSession,
                          palette: palette,
                          brightness: brightness,
                          onChanged: _focusNode.requestFocus,
                        ),
                        onEditKeys: () => showTerminalKeyRowsEditor(
                          context,
                          widget.themeController,
                        ),
                        onReconnect: () async {
                          await activeSession.disconnect();
                          await activeSession.connect();
                          _focusNode.requestFocus();
                        },
                      ),
                    ],
                    Expanded(
                      child: Container(
                        color: palette.terminalBackgroundFor(brightness),
                        child: IndexedStack(
                          index: widget.workspace.sessions.indexOf(
                            activeSession,
                          ),
                          children: [
                            for (final session in widget.workspace.sessions)
                              TerminalSurface(
                                key: ObjectKey(session),
                                session: session,
                                palette: palette,
                                brightness: brightness,
                                fontFamily: widget
                                    .themeController
                                    .terminalFont
                                    .fontFamily,
                                fontSize:
                                    widget.themeController.terminalFontSize,
                                onFontSizeChanged: (fontSize) {
                                  unawaited(
                                    widget.themeController.setTerminalFontSize(
                                      fontSize,
                                    ),
                                  );
                                },
                                predictiveEchoEnabled:
                                    session.host.predictiveEchoEnabled,
                                terminalMouseInput:
                                    widget.themeController.terminalMouseInput,
                                focusNode: session == activeSession
                                    ? _focusNode
                                    : null,
                                tmuxScrollMode:
                                    session == activeSession && _tmuxScrollMode,
                                onExitTmuxScrollMode: () {
                                  setState(() => _tmuxScrollMode = false);
                                  _focusNode.requestFocus();
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (_composeMode)
                      _ComposeInputBar(
                        key: _composeBarKey,
                        history: _composeHistory,
                        initialText: _composeDraft,
                        showVoiceButton:
                            widget.themeController.composeVoiceButton,
                        onSend: (line) {
                          // Send the line, then deliver Enter as a SEPARATE write a
                          // short moment later. Some remote TUIs (e.g. Claude Code
                          // and other Ink/readline apps) classify a single terminal
                          // read that contains a long line ending in CR as a *paste*
                          // and insert the trailing CR as a literal newline instead
                          // of submitting — so a wrapping compose line silently fails
                          // to send. Delivering Enter in its own read makes it an
                          // isolated keypress that submits regardless of line length.
                          activeSession.sendText(line);
                          Future.delayed(const Duration(milliseconds: 120), () {
                            activeSession.sendKey(TerminalKey.enter);
                          });
                          setState(() {
                            // De-duplicate: drop any earlier identical entry so the
                            // ring keeps distinct lines (re-sending a recalled line
                            // can't churn duplicates that evict good older ones).
                            _composeHistory.remove(line);
                            _composeHistory.add(line);
                            if (_composeHistory.length > _composeHistoryLimit) {
                              _composeHistory.removeAt(0);
                            }
                            _composeDraft = '';
                          });
                        },
                        onClose: (draft) {
                          setState(() {
                            _composeMode = false;
                            _composeDraft = draft; // preserve the unsent draft
                          });
                          _focusNode.requestFocus();
                        },
                      )
                    else
                      TerminalKeyboardBar(
                        controller: activeSession,
                        focusNode: _focusNode,
                        palette: palette,
                        brightness: brightness,
                        rows: widget.themeController.terminalKeyboardRows,
                        globalSnippets: widget.themeController.terminalSnippets,
                        fullscreen: _fullscreen,
                        onToggleFullscreen: _toggleFullscreen,
                        composeActive: _composeMode,
                        onToggleCompose: () =>
                            setState(() => _composeMode = !_composeMode),
                        onUpload: () =>
                            unawaited(_openUploadFlow(activeSession)),
                        onVoice: () => unawaited(_dictateFromKeyRow()),
                        tmuxPrefixKey: activeSession.host.tmuxPrefixKey,
                        tmuxCustomPrefix: activeSession.host.tmuxCustomPrefix,
                        tmuxScrollMode: _tmuxScrollMode,
                        onEnterTmuxScrollMode: () {
                          setState(() => _tmuxScrollMode = true);
                          _focusNode.requestFocus();
                        },
                        onExitTmuxScrollMode: () {
                          setState(() => _tmuxScrollMode = false);
                          _focusNode.requestFocus();
                        },
                      ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ComposeInputBar extends StatefulWidget {
  const _ComposeInputBar({
    required this.onSend,
    super.key,
    required this.onClose,
    this.history = const <String>[],
    this.initialText = '',
    this.showVoiceButton = true,
  });

  final ValueChanged<String> onSend;

  /// Called on close with the current (unsent) field text so the caller can
  /// preserve it — closing compose must not silently discard a draft.
  final ValueChanged<String> onClose;

  /// Recently sent lines, oldest first; shown most-recent-first in the recall
  /// menu. Deduplicated by the caller.
  final List<String> history;

  /// Draft text to restore into the field when compose reopens.
  final String initialText;

  /// Whether to offer the mic when a recognizer is installed (a setting).
  final bool showVoiceButton;

  @override
  State<_ComposeInputBar> createState() => _ComposeInputBarState();
}

class _ComposeInputBarState extends State<_ComposeInputBar>
    with WidgetsBindingObserver {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _voiceAvailable = false;
  late final AppLifecycleListener _lifecycle;

  /// Whether the on-screen keyboard was up when Conduit last lost the
  /// foreground. Android hides it on the way out and does not bring it back
  /// for the compose field, so the bar does that itself on return.
  bool _keyboardUpWhenLeft = false;

  /// Set when the bar asks for the keyboard on return, cleared once the
  /// keyboard has risen. Leaving again before then still counts as up.
  bool _keyboardRequested = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lifecycle = AppLifecycleListener(
      onInactive: _noteKeyboardOnLeave,
      onResume: _restoreKeyboardOnReturn,
    );
    if (widget.initialText.isNotEmpty) {
      _controller.value = TextEditingValue(
        text: widget.initialText,
        selection: TextSelection.collapsed(offset: widget.initialText.length),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _focusNode.requestFocus(),
    );
    VoiceInput.available().then((available) {
      if (mounted && available) setState(() => _voiceAvailable = true);
    });
  }

  /// Inserts what was said at the cursor, for the user to check and send.
  Future<void> _dictate() async {
    final text = await VoiceInput.listen();
    if (!mounted) return;
    if (text != null) insertDictation(text);
    _focusNode.requestFocus();
  }

  /// Puts dictated [text] at the cursor, with a space before it if needed.
  void insertDictation(String text) {
    final value = _controller.value;
    final selection = value.selection.isValid
        ? value.selection
        : TextSelection.collapsed(offset: value.text.length);
    final before = value.text.substring(0, selection.start);
    final insert = before.isEmpty || before.endsWith(' ') ? text : ' $text';
    _controller.value = value
        .replaced(selection, insert)
        .copyWith(
          selection: TextSelection.collapsed(
            offset: selection.start + insert.length,
          ),
        );
    _focusNode.requestFocus();
  }

  // Read from the window: the Scaffold strips the keyboard inset from its
  // body's MediaQuery.
  bool get _keyboardShowing => View.of(context).viewInsets.bottom > 0;

  @override
  void didChangeMetrics() {
    if (_keyboardRequested && _keyboardShowing) _keyboardRequested = false;
  }

  void _noteKeyboardOnLeave() {
    _keyboardUpWhenLeft = _keyboardRequested || _keyboardShowing;
  }

  void _restoreKeyboardOnReturn() {
    if (!_keyboardUpWhenLeft) return;
    _keyboardUpWhenLeft = false;
    _keyboardRequested = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _focusNode.requestFocus();
      unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.show'));
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lifecycle.dispose();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.replaceAll(RegExp(r'[\r\n]'), '');
    _controller.clear();
    if (text.isEmpty) {
      return;
    }
    widget.onSend(text);
    _focusNode.requestFocus();
  }

  void _recall(String line) {
    _controller.value = TextEditingValue(
      text: line,
      selection: TextSelection.collapsed(offset: line.length),
    );
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 8, 8),
        child: Row(
          children: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.history_rounded),
              tooltip: context.l10n.terminalRecallLine,
              enabled: widget.history.isNotEmpty,
              onSelected: _recall,
              // Opening the menu takes focus off the field (hiding the soft
              // keyboard). _recall restores focus on select; do the same on
              // cancel so the keyboard always returns after the menu closes.
              onCanceled: _focusNode.requestFocus,
              itemBuilder: (context) => [
                for (final line in widget.history.reversed)
                  PopupMenuItem<String>(
                    value: line,
                    child: Text(
                      line,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                autofocus: true,
                autocorrect: true,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                inputFormatters: [
                  // Gboard's action key is inconsistent: sometimes 'Send' (fires
                  // onSubmitted), sometimes 'Enter' (inserts a newline into the
                  // field). Catch the newline-insert path here so submitting is
                  // deterministic regardless of which the IME chooses.
                  TextInputFormatter.withFunction((oldValue, newValue) {
                    if (newValue.text.contains('\n') ||
                        newValue.text.contains('\r')) {
                      WidgetsBinding.instance.addPostFrameCallback(
                        (_) => _send(),
                      );
                      final clean = newValue.text.replaceAll(
                        RegExp(r'[\r\n]'),
                        '',
                      );
                      return TextEditingValue(
                        text: clean,
                        selection: TextSelection.collapsed(
                          offset: clean.length,
                        ),
                      );
                    }
                    return newValue;
                  }),
                ],
                decoration: InputDecoration(
                  isDense: true,
                  hintText: context.l10n.terminalComposeHint,
                  fillColor: scheme.surfaceContainerHighest,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(color: scheme.primary, width: 2),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            if (_voiceAvailable && widget.showVoiceButton)
              IconButton(
                icon: const Icon(Icons.mic_none_rounded),
                tooltip: context.l10n.terminalVoiceInput,
                onPressed: _dictate,
              ),
            const SizedBox(width: 4),
            IconButton.filledTonal(
              icon: const Icon(Icons.close_rounded),
              tooltip: context.l10n.terminalCloseCompose,
              onPressed: () => widget.onClose(_controller.text),
            ),
          ],
        ),
      ),
    );
  }
}
