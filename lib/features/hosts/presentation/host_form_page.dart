import 'dart:async';
import 'dart:convert';

import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/conduit_brand.dart';
import 'package:conduit/core/presentation/system_navigation_insets.dart';
import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/features/hosts/data/dartssh2_ssh_key_service.dart';
import 'package:conduit/features/hosts/domain/port_forward.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/domain/saved_key.dart';
import 'package:conduit/features/hosts/domain/ssh_key.dart';
import 'package:conduit/features/hosts/domain/ssh_target.dart';
import 'package:conduit/features/hosts/domain/wake_on_lan.dart';
import 'package:conduit/features/hosts/presentation/add_hardware_key_sheet.dart';
import 'package:conduit/features/hosts/presentation/keychain_controller.dart';
import 'package:conduit/features/hosts/presentation/public_key_sheet.dart';
import 'package:conduit/features/hosts/presentation/widgets/hardware_key_list.dart';
import 'package:conduit/features/hosts/presentation/widgets/host_form_chrome.dart';
import 'package:conduit/features/hosts/presentation/widgets/host_form_sections.dart';
import 'package:conduit/features/snippets/domain/terminal_snippet.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

class HostFormPage extends StatefulWidget {
  const HostFormPage({
    this.host,
    this.initialTarget,
    this.themeController,
    this.keyService = const Dartssh2SshKeyService(),
    this.bastionCandidates = const [],
    this.savedKeys = const [],
    this.onSaveKey,
    super.key,
  });

  final SavedHost? host;

  /// Prefills a new machine from an `ssh://` link. Ignored when [host] is set.
  final SshTarget? initialTarget;
  final ThemeController? themeController;
  final SshKeyService keyService;
  final List<SavedHost> bastionCandidates;

  /// The keychain's keys, offered for this machine (#158).
  final List<SavedKey> savedKeys;

  /// Adds a key to the keychain; null hides "Save to Keys".
  final Future<bool> Function(SavedKey key)? onSaveKey;

  @override
  State<HostFormPage> createState() => _HostFormPageState();
}

class _HostFormPageState extends State<HostFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _hostController = TextEditingController();
  final _portController = TextEditingController(text: '22');
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _privateKeyController = TextEditingController();
  final _passphraseController = TextEditingController();
  final _tagController = TextEditingController();
  final _bastionHostController = TextEditingController();
  final _bastionPortController = TextEditingController(text: '22');
  final _bastionUsernameController = TextEditingController();
  final _bastionPasswordController = TextEditingController();
  final _bastionPrivateKeyController = TextEditingController();
  final _bastionPassphraseController = TextEditingController();
  final _timeoutController = TextEditingController(text: '12');
  final _moshLocaleController = TextEditingController(text: 'C.UTF-8');
  final _moshPortsController = TextEditingController();
  final _moshCommandController = TextEditingController();
  final _portForwardsController = TextEditingController();
  final _wakeOnLanController = TextEditingController();
  final _tmuxSessionNameController = TextEditingController(
    text: defaultTmuxSessionName,
  );
  final _tmuxStartDirectoryController = TextEditingController();
  final _tmuxCustomPrefixController = TextEditingController();
  final _sftpStartDirectoryController = TextEditingController();
  final _uploadDirectoryController = TextEditingController();
  final FocusNode _tagFocusNode = FocusNode();
  SshAuthMethod _authMethod = SshAuthMethod.password;
  bool _showPassword = false;
  bool _showPassphrase = false;
  bool _sftpOnly = false;
  bool _useMosh = false;
  int? _uploadCleanupDays;
  bool _predictiveEchoEnabled = false;
  bool _externalAuthOfferKey = true;
  bool _forwardAgent = false;
  bool _bastionEnabled = false;
  bool _showBastionPassword = false;
  bool _showBastionPassphrase = false;
  String _bastionHostId = '';
  SshAuthMethod _bastionAuthMethod = SshAuthMethod.password;
  bool _startTmuxOnConnect = false;
  SessionManager _sessionManager = SessionManager.tmux;
  TmuxPrefixKey _tmuxPrefixKey = defaultTmuxPrefixKey;
  List<String> _tags = const [];
  List<HardwareKeyEntry> _hardwareKeys = const [];
  List<String> _keyIds = const [];

  /// Keychain keys of [kind] that this machine is set to use.
  bool _hasSavedKeys(SavedKeyKind kind) => widget.savedKeys.any(
    (key) => key.kind == kind && _keyIds.contains(key.id),
  );
  List<TerminalSnippet> _snippets = const [];
  String _connectSnippetId = '';
  final _hardwareKeyInspections = <String, SshKeyInspection>{};
  String? _hardwareKeysError;
  SshKeyInspection? _keyInspection;
  Timer? _verifyTimer;
  int _verifyToken = 0;

  static const _verifyDebounce = Duration(milliseconds: 350);

  bool get _isEditing => widget.host != null;

  bool get _usesKeyAuth =>
      _authMethod == SshAuthMethod.privateKey ||
      _authMethod == SshAuthMethod.hardwareKey;

  @override
  void initState() {
    super.initState();
    _privateKeyController.addListener(_recomputeKeyInspection);
    _passphraseController.addListener(_recomputeKeyInspection);
    final host = widget.host;
    if (host != null) {
      _nameController.text = host.name;
      _hostController.text = host.host;
      _portController.text = host.port.toString();
      _usernameController.text = host.username;
      _passwordController.text = host.password;
      _privateKeyController.text = host.privateKey;
      _passphraseController.text = host.passphrase;
      _tags = List<String>.from(host.tags);
      _keyIds = List<String>.from(host.keyIds);
      _hardwareKeys = List<HardwareKeyEntry>.from(
        host.authMethod == SshAuthMethod.hardwareKey
            ? host.effectiveHardwareKeys
            : host.hardwareKeys,
      );
      for (final entry in _hardwareKeys) {
        _inspectHardwareKey(entry);
      }
      final bastion = host.bastion;
      if (host.bastionHostId.trim().isNotEmpty) {
        _bastionEnabled = true;
        _bastionHostId = host.bastionHostId.trim();
      } else if (bastion != null && bastion.isConfigured) {
        _bastionEnabled = true;
        _bastionHostController.text = bastion.host;
        _bastionPortController.text = bastion.port.toString();
        _bastionUsernameController.text = bastion.username;
        _bastionAuthMethod =
            HostBastionSection.authMethods.contains(bastion.authMethod)
            ? bastion.authMethod
            : SshAuthMethod.password;
        _bastionPasswordController.text = bastion.password;
        _bastionPrivateKeyController.text = bastion.privateKey;
        _bastionPassphraseController.text = bastion.passphrase;
      }
      _timeoutController.text = host.connectionTimeoutSeconds.toString();
      _authMethod = host.authMethod;
      _sftpOnly = host.sftpOnly;
      _sftpStartDirectoryController.text = host.sftpStartDirectory;
      _useMosh = host.useMosh;
      _moshLocaleController.text = host.moshLocale;
      _moshPortsController.text = host.moshPorts;
      _moshCommandController.text = host.moshCommand;
      _portForwardsController.text = PortForward.formatLines(host.portForwards);
      _wakeOnLanController.text = host.wakeOnLan;
      _predictiveEchoEnabled = host.predictiveEchoEnabled;
      _externalAuthOfferKey = host.externalAuthOfferKey;
      _forwardAgent = host.forwardAgent;
      _startTmuxOnConnect = host.startTmuxOnConnect;
      _sessionManager = host.sessionManager;
      _tmuxPrefixKey = host.tmuxPrefixKey;
      _tmuxSessionNameController.text = host.tmuxSessionName;
      _tmuxStartDirectoryController.text = host.tmuxStartDirectory;
      _tmuxCustomPrefixController.text = host.tmuxCustomPrefix;
      _snippets = List<TerminalSnippet>.from(host.snippets);
      _connectSnippetId = host.connectSnippetId;
      _uploadDirectoryController.text = host.uploadDirectory;
      _uploadCleanupDays = host.uploadCleanupDays;
    } else {
      final target = widget.initialTarget;
      if (target != null) {
        _nameController.text = target.hasName ? target.name : target.host;
        _hostController.text = target.host;
        _portController.text = target.port.toString();
        _usernameController.text = target.username;
      }
    }
    _keyInspection = _cheapPreview();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _recomputeKeyInspection();
    });
  }

  SshKeyInspection? _cheapPreview() {
    if (_authMethod != SshAuthMethod.privateKey ||
        _privateKeyController.text.trim().isEmpty) {
      return null;
    }
    return widget.keyService.inspect(_privateKeyController.text);
  }

  void _inspectHardwareKey(HardwareKeyEntry entry) {
    if (entry.passphrase.isEmpty) {
      _hardwareKeyInspections[entry.id] = widget.keyService.inspect(
        entry.privateKey,
      );
      return;
    }
    unawaited(
      widget.keyService
          .verify(entry.privateKey, passphrase: entry.passphrase)
          .then((inspection) {
            if (!mounted) return;
            setState(() => _hardwareKeyInspections[entry.id] = inspection);
          }),
    );
  }

  void _recomputeKeyInspection() {
    _verifyTimer?.cancel();
    final token = ++_verifyToken;
    final preview = _cheapPreview();
    if (preview?.status == SshKeyStatus.needsPassphrase &&
        _passphraseController.text.isNotEmpty) {
      _setInspection(const SshKeyInspection.verifying());
      final key = _privateKeyController.text;
      final passphrase = _passphraseController.text;
      _verifyTimer = Timer(_verifyDebounce, () async {
        final result = await widget.keyService.verify(
          key,
          passphrase: passphrase,
        );
        if (!mounted || token != _verifyToken) return;
        _setInspection(result);
      });
    } else {
      _setInspection(preview);
    }
  }

  void _setInspection(SshKeyInspection? next) {
    if (next?.status == _keyInspection?.status &&
        next?.details?.fingerprintSha256 ==
            _keyInspection?.details?.fingerprintSha256) {
      return;
    }
    setState(() => _keyInspection = next);
  }

  @override
  void dispose() {
    _verifyTimer?.cancel();
    _nameController.dispose();
    _hostController.dispose();
    _portController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _privateKeyController.dispose();
    _passphraseController.dispose();
    _tagController.dispose();
    _tagFocusNode.dispose();
    _bastionHostController.dispose();
    _bastionPortController.dispose();
    _bastionUsernameController.dispose();
    _bastionPasswordController.dispose();
    _bastionPrivateKeyController.dispose();
    _bastionPassphraseController.dispose();
    _timeoutController.dispose();
    _moshLocaleController.dispose();
    _moshPortsController.dispose();
    _moshCommandController.dispose();
    _portForwardsController.dispose();
    _wakeOnLanController.dispose();
    _tmuxSessionNameController.dispose();
    _tmuxStartDirectoryController.dispose();
    _tmuxCustomPrefixController.dispose();
    _uploadDirectoryController.dispose();
    _sftpStartDirectoryController.dispose();
    super.dispose();
  }

  void _addTag(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;
    if (_tags.any((t) => t.toLowerCase() == trimmed.toLowerCase())) {
      _tagController.clear();
      return;
    }
    setState(() {
      _tags = [..._tags, trimmed];
      _tagController.clear();
    });
  }

  void _removeTag(String tag) {
    setState(() {
      _tags = _tags.where((t) => t != tag).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final palette = widget.themeController?.palette;
    final body = SafeArea(
      bottom: shouldApplyBottomSafeArea(context),
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            HostFormHeader(
              title: _isEditing
                  ? context.l10n.hostFormEditTitle
                  : context.l10n.hostFormNewTitle,
              onBack: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: 12),
            HostConnectionSection(
              nameController: _nameController,
              hostController: _hostController,
              portController: _portController,
              usernameController: _usernameController,
              requiredValidator: _required,
              portValidator: _validatePort,
            ),
            const SizedBox(height: 24),
            HostAuthenticationSection(
              authMethod: _authMethod,
              passwordController: _passwordController,
              privateKeyController: _privateKeyController,
              passphraseController: _passphraseController,
              showPassword: _showPassword,
              showPassphrase: _showPassphrase,
              forwardAgent: _forwardAgent,
              externalAuthOfferKey: _externalAuthOfferKey,
              keyInspection: _keyInspection,
              hardwareKeys: _hardwareKeys,
              hardwareKeyInspections: _hardwareKeyInspections,
              hardwareKeysError: _hardwareKeysError,
              savedKeys: widget.savedKeys,
              selectedKeyIds: _keyIds,
              onToggleSavedKey: (key, selected) => setState(() {
                _keyIds = selected
                    ? [..._keyIds, key.id]
                    : _keyIds.where((id) => id != key.id).toList();
                _hardwareKeysError = null;
              }),
              onSaveToKeys: widget.onSaveKey == null ? null : _saveToKeys,
              keyMaterialValidator: _validateKeyMaterial,
              onAuthMethodChanged: _changeAuthMethod,
              onTogglePasswordVisibility: () =>
                  setState(() => _showPassword = !_showPassword),
              onTogglePassphraseVisibility: () =>
                  setState(() => _showPassphrase = !_showPassphrase),
              onPasteKey: _pasteKey,
              onImportKeyFile: _importKeyFile,
              onGenerateKey: _generateKey,
              onViewPublicKey: _viewPublicKey,
              onAddHardwareKey: _addHardwareKey,
              onRenameHardwareKey: _renameHardwareKey,
              onRemoveHardwareKey: _removeHardwareKey,
              onViewHardwareKeyPublicKey: _viewHardwareKeyPublicKey,
              onForwardAgentChanged: (value) =>
                  setState(() => _forwardAgent = value),
              onExternalAuthOfferKeyChanged: (value) =>
                  setState(() => _externalAuthOfferKey = value),
            ),
            const SizedBox(height: 24),
            HostBastionSection(
              enabled: _bastionEnabled,
              hostController: _bastionHostController,
              portController: _bastionPortController,
              usernameController: _bastionUsernameController,
              passwordController: _bastionPasswordController,
              privateKeyController: _bastionPrivateKeyController,
              passphraseController: _bastionPassphraseController,
              authMethod: _bastionAuthMethod,
              bastionHostId: _bastionHostId,
              candidates: widget.bastionCandidates,
              showPassword: _showBastionPassword,
              showPassphrase: _showBastionPassphrase,
              requiredValidator: _required,
              portValidator: _validatePort,
              onEnabledChanged: (value) =>
                  setState(() => _bastionEnabled = value),
              onBastionHostChanged: (value) =>
                  setState(() => _bastionHostId = value),
              onAuthMethodChanged: (value) =>
                  setState(() => _bastionAuthMethod = value),
              onTogglePasswordVisibility: () =>
                  setState(() => _showBastionPassword = !_showBastionPassword),
              onTogglePassphraseVisibility: () => setState(
                () => _showBastionPassphrase = !_showBastionPassphrase,
              ),
            ),
            const SizedBox(height: 24),
            HostAdvancedSection(
              tags: _tags,
              tagController: _tagController,
              tagFocusNode: _tagFocusNode,
              timeoutController: _timeoutController,
              moshLocaleController: _moshLocaleController,
              moshPortsController: _moshPortsController,
              moshCommandController: _moshCommandController,
              portForwardsController: _portForwardsController,
              portForwardsValidator: _validatePortForwards,
              wakeOnLanController: _wakeOnLanController,
              wakeOnLanValidator: _validateWakeOnLan,
              tmuxSessionNameController: _tmuxSessionNameController,
              tmuxStartDirectoryController: _tmuxStartDirectoryController,
              tmuxCustomPrefixController: _tmuxCustomPrefixController,
              uploadDirectoryController: _uploadDirectoryController,
              sftpOnly: _sftpOnly,
              sftpStartDirectoryController: _sftpStartDirectoryController,
              useMosh: _useMosh,
              predictiveEchoEnabled: _predictiveEchoEnabled,
              startTmuxOnConnect: _startTmuxOnConnect,
              sessionManager: _sessionManager,
              tmuxPrefixKey: _tmuxPrefixKey,
              uploadCleanupDays: _uploadCleanupDays,
              snippets: _snippets,
              connectSnippetId: _connectSnippetId,
              timeoutValidator: _validateTimeout,
              moshPortsValidator: _validateMoshPorts,
              onAddTag: _addTag,
              onRemoveTag: _removeTag,
              onSftpOnlyChanged: (value) => setState(() {
                _sftpOnly = value;
                if (value) {
                  _useMosh = false;
                  _predictiveEchoEnabled = false;
                  _startTmuxOnConnect = false;
                  _connectSnippetId = '';
                }
              }),
              onUseMoshChanged: (value) => setState(() {
                _useMosh = value;
                if (value) {
                  _predictiveEchoEnabled = false;
                }
              }),
              onPredictiveEchoChanged: (value) =>
                  setState(() => _predictiveEchoEnabled = value),
              onStartTmuxOnConnectChanged: (value) =>
                  setState(() => _startTmuxOnConnect = value),
              onSessionManagerChanged: (value) =>
                  setState(() => _sessionManager = value),
              onTmuxPrefixKeyChanged: (value) =>
                  setState(() => _tmuxPrefixKey = value),
              onUploadCleanupDaysChanged: (value) =>
                  setState(() => _uploadCleanupDays = value),
              onSnippetsChanged: (snippets) => setState(() {
                _snippets = snippets;
                if (!_snippets.any(
                  (snippet) => snippet.id == _connectSnippetId,
                )) {
                  _connectSnippetId = '';
                }
              }),
              onConnectSnippetChanged: (snippetId) =>
                  setState(() => _connectSnippetId = snippetId),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.check_rounded),
                label: Text(
                  _isEditing
                      ? context.l10n.hostFormSave
                      : context.l10n.hostFormAdd,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                context.l10n.hostFormStoredLocally,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      body: palette == null
          ? body
          : ConduitBackdrop(palette: palette, child: body),
    );
  }

  void _changeAuthMethod(SshAuthMethod method) {
    setState(() {
      _authMethod = method;
      _hardwareKeysError = null;
    });
    if (method == SshAuthMethod.hardwareKey) {
      _adoptStubFromPrivateKeyField();
    }
    _recomputeKeyInspection();
  }

  void _adoptStubFromPrivateKeyField() {
    final text = _privateKeyController.text.trim();
    if (text.isEmpty || _hardwareKeys.isNotEmpty) return;
    final inspection = widget.keyService.inspect(
      text,
      passphrase: _passphraseController.text,
    );
    final details = inspection.details;
    if (inspection.status != SshKeyStatus.securityKeyStub || details == null) {
      return;
    }
    final entry = HardwareKeyEntry(
      id: const Uuid().v4(),
      privateKey: text,
      label: details.comment.trim(),
      passphrase: _passphraseController.text,
    );
    setState(() {
      _hardwareKeys = [entry];
      _hardwareKeyInspections[entry.id] = inspection;
      _privateKeyController.clear();
      _passphraseController.clear();
    });
  }

  Future<void> _addHardwareKey() async {
    final fingerprints = <String>{
      for (final inspection in _hardwareKeyInspections.values)
        if (inspection.details != null) inspection.details!.fingerprintSha256,
    };
    final added = await showAddHardwareKeySheet(
      context: context,
      keyService: widget.keyService,
      existingFingerprints: fingerprints,
      existingStubs: {
        for (final entry in _hardwareKeys) entry.privateKey.trim(),
      },
    );
    if (added == null || !mounted) return;
    setState(() {
      _hardwareKeys = [..._hardwareKeys, added.entry];
      _hardwareKeyInspections[added.entry.id] = added.inspection;
      _hardwareKeysError = null;
    });
  }

  Future<void> _renameHardwareKey(HardwareKeyEntry entry) async {
    final index = _hardwareKeys.indexWhere((key) => key.id == entry.id);
    if (index < 0) return;
    final controller = TextEditingController(
      text: displayLabelForHardwareKey(
        context.l10n,
        entry,
        index,
        _hardwareKeyInspections[entry.id],
      ),
    );
    final label = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.hostFormRenameHardwareKey),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: context.l10n.labelLabel),
          textInputAction: TextInputAction.done,
          onSubmitted: (value) => Navigator.of(context).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: Text(context.l10n.actionRename),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
    if (label == null || !mounted) return;
    setState(() {
      _hardwareKeys = [
        for (final key in _hardwareKeys)
          key.id == entry.id ? key.copyWith(label: label.trim()) : key,
      ];
    });
  }

  Future<void> _removeHardwareKey(HardwareKeyEntry entry) async {
    final index = _hardwareKeys.indexWhere((key) => key.id == entry.id);
    if (index < 0) return;
    final label = displayLabelForHardwareKey(
      context.l10n,
      entry,
      index,
      _hardwareKeyInspections[entry.id],
    );
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.hostFormRemoveHardwareKeyTitle(label)),
        content: Text(context.l10n.hostFormRemoveHardwareKeyBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.actionRemove),
          ),
        ],
      ),
    );
    if (remove != true || !mounted) return;
    setState(() {
      _hardwareKeys = _hardwareKeys
          .where((key) => key.id != entry.id)
          .toList(growable: false);
      _hardwareKeyInspections.remove(entry.id);
    });
  }

  void _viewHardwareKeyPublicKey(HardwareKeyEntry entry) {
    final details = _hardwareKeyInspections[entry.id]?.details;
    if (details == null) return;
    showPublicKeySheet(context: context, details: details);
  }

  Future<void> _pasteKey() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.isEmpty) return;
    if (!mounted) return;
    if (_privateKeyController.text.isNotEmpty && !await _confirmReplaceKey()) {
      return;
    }
    _privateKeyController.text = text;
  }

  Future<void> _importKeyFile() async {
    final FilePickerResult? result;
    try {
      result = await FilePicker.pickFiles(withData: true);
    } catch (_) {
      if (mounted) _showSnack(context.l10n.commonFilePickerFailed);
      return;
    }
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null) {
      if (mounted) _showSnack(context.l10n.commonFileReadFailed);
      return;
    }
    final String text;
    try {
      text = utf8.decode(bytes);
    } catch (_) {
      if (mounted) _showSnack(context.l10n.hostFormNotTextKey);
      return;
    }
    if (!mounted) return;
    if (_privateKeyController.text.isNotEmpty && !await _confirmReplaceKey()) {
      return;
    }
    _privateKeyController.text = text.trim();
    if (!mounted) return;
    _showSnack(
      _cheapPreview()?.status == SshKeyStatus.invalid
          ? context.l10n.hostFormNotPrivateKey
          : context.l10n.hostFormImported(file.name),
    );
  }

  Future<void> _generateKey() async {
    if (_privateKeyController.text.isNotEmpty && !await _confirmReplaceKey()) {
      return;
    }
    if (!mounted) return;
    final options = await _promptGenerateOptions();
    if (options == null) return;
    final GeneratedSshKey generated;
    try {
      generated = widget.keyService.generateEd25519(
        comment: options.comment.trim(),
        passphrase: options.passphrase,
      );
    } catch (_) {
      if (mounted) _showSnack(context.l10n.hostFormGenerateFailed);
      return;
    }
    setState(() => _authMethod = SshAuthMethod.privateKey);
    _passphraseController.text = options.passphrase;
    _privateKeyController.text = generated.privateKeyPem;
    if (!mounted) return;
    await showPublicKeySheet(
      context: context,
      details: generated.details,
      freshlyGenerated: true,
    );
  }

  void _viewPublicKey() {
    final details = _keyInspection?.details;
    if (details == null) return;
    showPublicKeySheet(context: context, details: details);
  }

  Future<bool> _confirmReplaceKey() async {
    final replace = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.hostFormReplaceKeyTitle),
        content: Text(context.l10n.hostFormReplaceKeyBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.actionReplace),
          ),
        ],
      ),
    );
    return replace ?? false;
  }

  Future<({String comment, String passphrase})?> _promptGenerateOptions() {
    final username = _usernameController.text.trim();
    final commentController = TextEditingController(
      text: username.isEmpty ? 'conduit' : '$username@conduit',
    );
    final passphraseController = TextEditingController();
    return showDialog<({String comment, String passphrase})>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.hostFormGenerateKeyTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.hostFormGenerateKeyBody),
            const SizedBox(height: 16),
            TextField(
              controller: commentController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: context.l10n.labelLabel,
                helperText: context.l10n.hostFormKeyLabelHint,
                helperMaxLines: 2,
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: passphraseController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: context.l10n.hostFormKeyPassphrase,
                helperText: context.l10n.hostFormKeyPassphraseHint,
                helperMaxLines: 2,
              ),
              textInputAction: TextInputAction.done,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.actionCancel),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pop((
              comment: commentController.text,
              passphrase: passphraseController.text,
            )),
            icon: const Icon(Icons.auto_awesome_rounded, size: 18),
            label: Text(context.l10n.actionGenerate),
          ),
        ],
      ),
    ).whenComplete(() {
      commentController.dispose();
      passphraseController.dispose();
    });
  }

  /// Moves the key typed on this machine into the keychain and uses it
  /// from there.
  Future<void> _saveToKeys() async {
    final save = widget.onSaveKey;
    final pem = _privateKeyController.text.trim();
    if (save == null || pem.isEmpty) return;
    if (_validateKeyMaterial(pem) != null) {
      _formKey.currentState!.validate();
      return;
    }
    final l10n = context.l10n;
    final comment = _keyInspection?.details?.comment.trim() ?? '';
    final name = _nameController.text.trim();
    final key = SavedKey(
      id: KeychainController.newId(),
      name: comment.isNotEmpty
          ? comment
          : (name.isNotEmpty ? name : l10n.keysTitle),
      kind: SavedKeyKind.privateKey,
      privateKey: pem,
      passphrase: _passphraseController.text,
    );
    if (!await save(key) || !mounted) return;
    setState(() {
      _keyIds = [..._keyIds, key.id];
      _privateKeyController.clear();
      _passphraseController.clear();
    });
    _showSnack(l10n.hostFormSavedToKeys);
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    // Validate the key here too: the form builds lazily, so a key field
    // scrolled out of view is skipped by validate().
    if (_authMethod == SshAuthMethod.privateKey &&
        !_hasSavedKeys(SavedKeyKind.privateKey) &&
        _validateKeyMaterial(_privateKeyController.text) != null) {
      _showSnack(
        _validateKeyMaterial(_privateKeyController.text) ??
            context.l10n.hostFormPrivateKeyEmpty,
      );
      return;
    }

    if (_authMethod == SshAuthMethod.hardwareKey &&
        _hardwareKeys.isEmpty &&
        !_hasSavedKeys(SavedKeyKind.hardwareKey)) {
      setState(() {
        _hardwareKeysError = context.l10n.hostFormNeedHardwareKey;
      });
      return;
    }

    if (_tagController.text.trim().isNotEmpty) {
      _addTag(_tagController.text);
    }

    final currentHost = widget.host;
    final bastionHostId = _bastionEnabled ? _bastionHostId.trim() : '';
    final bastion = _bastionEnabled && bastionHostId.isEmpty
        ? SshBastion(
            host: _bastionHostController.text.trim(),
            port: int.tryParse(_bastionPortController.text) ?? 22,
            username: _bastionUsernameController.text.trim(),
            authMethod: _bastionAuthMethod,
            password: _bastionAuthMethod == SshAuthMethod.password
                ? _bastionPasswordController.text
                : '',
            privateKey: _bastionAuthMethod == SshAuthMethod.privateKey
                ? _bastionPrivateKeyController.text
                : '',
            passphrase: _bastionAuthMethod == SshAuthMethod.privateKey
                ? _bastionPassphraseController.text
                : '',
          )
        : null;
    final savedHost = SavedHost(
      id: currentHost?.id ?? const Uuid().v4(),
      name: _nameController.text.trim(),
      host: _hostController.text.trim(),
      port: int.parse(_portController.text),
      username: _usernameController.text.trim(),
      authMethod: _authMethod,
      // Key hosts may keep an optional password for servers that demand
      // one after the key (AuthenticationMethods publickey,password).
      password: _authMethod == SshAuthMethod.password || _usesKeyAuth
          ? _passwordController.text
          : '',
      privateKey: _authMethod == SshAuthMethod.privateKey
          ? _privateKeyController.text
          : '',
      passphrase: _authMethod == SshAuthMethod.privateKey
          ? _passphraseController.text
          : '',
      keyIds: [
        for (final id in _keyIds)
          if (widget.savedKeys.any(
            (key) => key.id == id && key.authMethod == _authMethod,
          ))
            id,
      ],
      hardwareKeys: _authMethod == SshAuthMethod.hardwareKey
          ? List<HardwareKeyEntry>.unmodifiable(_hardwareKeys)
          : const [],
      externalAuthOfferKey: _externalAuthOfferKey,
      forwardAgent: _usesKeyAuth && _forwardAgent,
      tags: _tags,
      connectionTimeoutSeconds: int.parse(_timeoutController.text),
      useMosh: _useMosh,
      moshLocale: _moshLocaleController.text.trim().isEmpty
          ? 'C.UTF-8'
          : _moshLocaleController.text.trim(),
      moshPorts: _useMosh ? _moshPortsController.text.trim() : '',
      moshCommand: _useMosh ? _moshCommandController.text.trim() : '',
      wakeOnLan: _wakeOnLanController.text.trim(),
      portForwards: _sftpOnly
          ? const []
          : PortForward.parseLines(_portForwardsController.text),
      predictiveEchoEnabled: _predictiveEchoEnabled,
      startTmuxOnConnect: _startTmuxOnConnect,
      sessionManager: _sessionManager,
      tmuxPrefixKey: _tmuxPrefixKey,
      // Empty means Herdr's own default session.
      tmuxSessionName:
          _tmuxSessionNameController.text.trim().isEmpty &&
              _sessionManager != SessionManager.herdr
          ? defaultTmuxSessionName
          : _tmuxSessionNameController.text.trim(),
      tmuxStartDirectory: _tmuxStartDirectoryController.text.trim(),
      tmuxCustomPrefix: _tmuxCustomPrefixController.text.trim(),
      uploadDirectory: _uploadDirectoryController.text.trim(),
      uploadCleanupDays: _uploadCleanupDays,
      snippets: List<TerminalSnippet>.unmodifiable(_snippets),
      connectSnippetId:
          _snippets.any((snippet) => snippet.id == _connectSnippetId)
          ? _connectSnippetId
          : '',
      lastConnectedAt: currentHost?.lastConnectedAt,
      sftpOnly: _sftpOnly,
      sftpStartDirectory: _sftpStartDirectoryController.text.trim(),
      bastion: bastion,
      bastionHostId: bastionHostId,
    );

    Navigator.of(context).pop(savedHost);
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return context.l10n.commonRequired;
    }
    return null;
  }

  String? _validateKeyMaterial(String? value) {
    if ((value ?? '').trim().isEmpty &&
        _hasSavedKeys(SavedKeyKind.privateKey)) {
      return null;
    }
    final required = _required(value);
    if (required != null) {
      return required;
    }
    final inspection = widget.keyService.inspect(
      value!,
      passphrase: _passphraseController.text,
    );
    return switch (inspection.status) {
      SshKeyStatus.needsPassphrase => context.l10n.hostFormEnterKeyPassphrase,
      SshKeyStatus.verifying => null,
      SshKeyStatus.wrongPassphrase => context.l10n.hostKeyPassphraseMismatch,
      SshKeyStatus.invalid => context.l10n.hostFormInvalidPrivateKey,
      SshKeyStatus.securityKeyStub => context.l10n.hostFormStubUseHardwareKey,
      SshKeyStatus.valid => null,
    };
  }

  String? _validatePort(String? value) {
    final port = int.tryParse(value ?? '');
    if (port == null || port < 1 || port > 65535) return '1-65535';
    return null;
  }

  String? _validateTimeout(String? value) {
    final timeout = int.tryParse(value ?? '');
    if (timeout == null || timeout < 3 || timeout > 120) return '3-120';
    return null;
  }

  String? _validateWakeOnLan(String? value) {
    if ((value ?? '').trim().isEmpty) return null;
    try {
      WakeOnLanTarget.parse(value!);
      return null;
    } on FormatException catch (error) {
      return error.message;
    }
  }

  String? _validatePortForwards(String? value) {
    try {
      PortForward.parseLines(value ?? '');
      return null;
    } on FormatException catch (error) {
      return error.message;
    }
  }

  String? _validateMoshPorts(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (MoshPortRange.tryParse(trimmed) == null) {
      return context.l10n.hostFormInvalidPort;
    }
    return null;
  }
}
