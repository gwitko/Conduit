import 'dart:async';
import 'dart:convert';

import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/features/hosts/data/dartssh2_ssh_key_service.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/domain/saved_key.dart';
import 'package:conduit/features/hosts/domain/ssh_key.dart';
import 'package:conduit/features/hosts/presentation/add_hardware_key_sheet.dart';
import 'package:conduit/features/hosts/presentation/authorize_key_page.dart';
import 'package:conduit/features/hosts/presentation/hosts_controller.dart';
import 'package:conduit/features/hosts/presentation/keychain_controller.dart';
import 'package:conduit/features/hosts/presentation/public_key_sheet.dart';
import 'package:conduit/features/hosts/presentation/widgets/key_source_actions.dart';
import 'package:conduit/features/terminal/data/authorized_keys_installer.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The shared keychain (#158): keys saved once and used by many machines.
class KeysPage extends StatelessWidget {
  const KeysPage({
    required this.keychain,
    required this.hosts,
    this.keyService = const Dartssh2SshKeyService(),
    this.installer,
    super.key,
  });

  final KeychainController keychain;
  final HostsController hosts;
  final SshKeyService keyService;

  /// Adds another device's key to machines (#135); hidden when null.
  final AuthorizedKeysInstaller? installer;

  /// Machines that still store their own key, which Import can move here.
  int get _importable => hosts.hosts
      .where(
        (host) => switch (host.authMethod) {
          SshAuthMethod.privateKey => host.privateKey.trim().isNotEmpty,
          SshAuthMethod.hardwareKey => host.effectiveHardwareKeys.isNotEmpty,
          _ => false,
        },
      )
      .length;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.keysTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.keysAdd),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([keychain, hosts]),
        builder: (context, _) {
          final theme = Theme.of(context);
          final importable = _importable;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  l10n.keysCaption,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (installer != null) ...[
                ExpressiveGroup(
                  children: [
                    ExpressiveTile(
                      leading: const ShapeAvatar(
                        icon: Icons.how_to_reg_rounded,
                        size: 40,
                        tone: ExpressiveTone.secondary,
                      ),
                      title: Text(l10n.keysAuthorizeTitle),
                      subtitle: Text(l10n.keysAuthorizeHint),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => AuthorizeKeyPage(
                            hosts: hosts,
                            installer: installer!,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              if (keychain.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    keychain.errorMessage!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              if (importable > 0 && keychain.isLoaded) ...[
                ExpressiveGroup(
                  children: [
                    ExpressiveTile(
                      leading: const ShapeAvatar(
                        icon: Icons.move_down_rounded,
                        size: 40,
                        tone: ExpressiveTone.tertiary,
                      ),
                      title: Text(l10n.keysImportTitle),
                      subtitle: Text(l10n.keysImportHint(importable)),
                      onTap: () => _import(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              if (keychain.keys.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Text(
                    l10n.keysEmpty,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                ExpressiveGroup(
                  children: [
                    for (final key in keychain.keys)
                      _KeyTile(
                        savedKey: key,
                        details: keyService.inspect(key.privateKey).details,
                        machines: keychain.machinesUsing(key.id).length,
                        onTap: () => _showKey(context, key),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _add(BuildContext context) async {
    final l10n = context.l10n;
    final kind = await showModalBottomSheet<SavedKeyKind>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: ExpressiveGroup(
            children: [
              ExpressiveTile(
                leading: const ShapeAvatar(
                  icon: Icons.vpn_key_outlined,
                  size: 40,
                ),
                title: Text(l10n.keysAddPrivate),
                subtitle: Text(l10n.keysAddPrivateHint),
                onTap: () => Navigator.of(context).pop(SavedKeyKind.privateKey),
              ),
              ExpressiveTile(
                leading: const ShapeAvatar(
                  icon: Icons.security_rounded,
                  size: 40,
                  tone: ExpressiveTone.secondary,
                ),
                title: Text(l10n.keysAddHardware),
                subtitle: Text(l10n.keysAddHardwareHint),
                onTap: () =>
                    Navigator.of(context).pop(SavedKeyKind.hardwareKey),
              ),
            ],
          ),
        ),
      ),
    );
    if (kind == null || !context.mounted) return;

    if (kind == SavedKeyKind.privateKey) {
      final key = await Navigator.of(context).push<SavedKey>(
        MaterialPageRoute(
          builder: (_) => SavedKeyEditorPage(keyService: keyService),
        ),
      );
      if (key != null && context.mounted) {
        await _guard(context, () => keychain.save(key));
      }
      return;
    }

    final added = await showAddHardwareKeySheet(
      context: context,
      keyService: keyService,
      existingFingerprints: {
        for (final key in keychain.keys)
          if (keyService.inspect(key.privateKey).details case final details?)
            details.fingerprintSha256,
      },
      existingStubs: {for (final key in keychain.keys) key.privateKey.trim()},
    );
    if (added == null || !context.mounted) return;
    final details = added.inspection.details;
    await _guard(
      context,
      () => keychain.save(
        SavedKey(
          id: KeychainController.newId(),
          name: added.entry.label.trim().isNotEmpty
              ? added.entry.label.trim()
              : (details?.comment.trim().isNotEmpty ?? false)
              ? details!.comment.trim()
              : l10n.keysDefaultHardwareName,
          kind: SavedKeyKind.hardwareKey,
          privateKey: added.entry.privateKey,
          passphrase: added.entry.passphrase,
        ),
      ),
    );
  }

  Future<void> _showKey(BuildContext context, SavedKey key) async {
    final l10n = context.l10n;
    final details = keyService.inspect(key.privateKey).details;
    final action = await showModalBottomSheet<_KeyAction>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                child: Text(
                  key.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              ExpressiveGroup(
                children: [
                  ExpressiveTile(
                    leading: const Icon(Icons.dns_outlined),
                    title: Text(l10n.keysMachines),
                    subtitle: Text(
                      l10n.keysUsedBy(keychain.machinesUsing(key.id).length),
                    ),
                    onTap: () => Navigator.of(context).pop(_KeyAction.machines),
                  ),
                  if (details != null)
                    ExpressiveTile(
                      leading: const Icon(Icons.key_rounded),
                      title: Text(l10n.keysPublicKey),
                      subtitle: Text(details.fingerprintSha256),
                      onTap: () =>
                          Navigator.of(context).pop(_KeyAction.publicKey),
                    ),
                  ExpressiveTile(
                    leading: const Icon(Icons.edit_outlined),
                    title: Text(l10n.keysEdit),
                    subtitle: Text(l10n.keysEditHint),
                    onTap: () => Navigator.of(context).pop(_KeyAction.edit),
                  ),
                  ExpressiveTile(
                    leading: Icon(
                      Icons.delete_outline_rounded,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    title: Text(l10n.actionDelete),
                    onTap: () => Navigator.of(context).pop(_KeyAction.delete),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _KeyAction.machines:
        await _pickMachines(context, key);
      case _KeyAction.publicKey:
        if (details != null) {
          await showPublicKeySheet(context: context, details: details);
        }
      case _KeyAction.edit:
        final edited = await Navigator.of(context).push<SavedKey>(
          MaterialPageRoute(
            builder: (_) =>
                SavedKeyEditorPage(keyService: keyService, initial: key),
          ),
        );
        if (edited != null && context.mounted) {
          await _guard(context, () => keychain.save(edited));
        }
      case _KeyAction.delete:
        await _delete(context, key);
    }
  }

  Future<void> _pickMachines(BuildContext context, SavedKey key) async {
    final l10n = context.l10n;
    final eligible = [
      for (final host in hosts.sortedHosts)
        if (!host.isLocal && host.authMethod == key.authMethod) host,
    ];
    final selected = {
      for (final host in keychain.machinesUsing(key.id)) host.id,
    };
    final result = await showDialog<Set<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l10n.keysMachinesTitle(key.name)),
          content: SizedBox(
            width: double.maxFinite,
            child: eligible.isEmpty
                ? Text(
                    key.kind == SavedKeyKind.hardwareKey
                        ? l10n.keysNoHardwareMachines
                        : l10n.keysNoKeyMachines,
                  )
                : ListView(
                    shrinkWrap: true,
                    children: [
                      for (final host in eligible)
                        CheckboxListTile(
                          value: selected.contains(host.id),
                          title: Text(host.name),
                          subtitle: Text(host.endpoint),
                          onChanged: (value) => setState(() {
                            if (value ?? false) {
                              selected.add(host.id);
                            } else {
                              selected.remove(host.id);
                            }
                          }),
                        ),
                    ],
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.actionCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(selected),
              child: Text(l10n.actionSave),
            ),
          ],
        ),
      ),
    );
    if (result == null || !context.mounted) return;
    await _guard(context, () => keychain.setMachines(key.id, result));
  }

  Future<void> _delete(BuildContext context, SavedKey key) async {
    final l10n = context.l10n;
    final users = keychain.machinesUsing(key.id);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.keysDeleteTitle(key.name)),
        content: Text(
          users.isEmpty
              ? l10n.keysDeleteUnused
              : l10n.keysDeleteUsed(users.map((host) => host.name).join(', ')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.actionDelete),
          ),
        ],
      ),
    );
    if ((confirmed ?? false) && context.mounted) {
      await _guard(context, () => keychain.delete(key.id));
    }
  }

  Future<void> _import(BuildContext context) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    await _guard(context, () async {
      final added = await keychain.importFromMachines();
      messenger.showSnackBar(SnackBar(content: Text(l10n.keysImported(added))));
    });
  }

  /// Runs a keychain change, reporting a failure instead of throwing.
  Future<void> _guard(BuildContext context, Future<void> Function() run) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.l10n.keysSaveFailed;
    try {
      await run();
    } on Object catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('$failed: $error')));
    }
  }
}

enum _KeyAction { machines, publicKey, edit, delete }

class _KeyTile extends StatelessWidget {
  const _KeyTile({
    required this.savedKey,
    required this.details,
    required this.machines,
    required this.onTap,
  });

  final SavedKey savedKey;
  final SshKeyDetails? details;
  final int machines;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hardware = savedKey.kind == SavedKeyKind.hardwareKey;
    final fingerprint = details?.fingerprintSha256;
    return ExpressiveTile(
      leading: ShapeAvatar(
        icon: hardware ? Icons.security_rounded : Icons.vpn_key_outlined,
        size: 40,
        tone: hardware ? ExpressiveTone.secondary : ExpressiveTone.primary,
      ),
      title: Text(savedKey.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          details?.algorithm.label ?? l10n.keysEncrypted,
          if (fingerprint != null)
            fingerprint.length > 20
                ? '${fingerprint.substring(0, 20)}…'
                : fingerprint,
          l10n.keysUsedBy(machines),
        ].join(' · '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

/// Adds a private key to the keychain, or renames or replaces one. Replacing
/// the key material rotates it for every machine using it.
class SavedKeyEditorPage extends StatefulWidget {
  const SavedKeyEditorPage({required this.keyService, this.initial, super.key});

  final SshKeyService keyService;
  final SavedKey? initial;

  @override
  State<SavedKeyEditorPage> createState() => _SavedKeyEditorPageState();
}

class _SavedKeyEditorPageState extends State<SavedKeyEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late final _key = TextEditingController(
    text: widget.initial?.privateKey ?? '',
  );
  late final _passphrase = TextEditingController(
    text: widget.initial?.passphrase ?? '',
  );
  late bool _requireApproval = widget.initial?.requireApproval ?? false;
  bool _showPassphrase = false;
  bool _saving = false;
  String? _keyError;

  @override
  void dispose() {
    _name.dispose();
    _key.dispose();
    _passphrase.dispose();
    super.dispose();
  }

  void _snack(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _paste() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (text != null && text.isNotEmpty) _key.text = text.trim();
  }

  Future<void> _importFile() async {
    final FilePickerResult? result;
    try {
      result = await FilePicker.pickFiles(withData: true);
    } catch (_) {
      if (mounted) _snack(context.l10n.commonFilePickerFailed);
      return;
    }
    final bytes = result?.files.firstOrNull?.bytes;
    if (bytes == null) return;
    try {
      _key.text = utf8.decode(bytes).trim();
    } on FormatException {
      if (mounted) _snack(context.l10n.hostFormNotTextKey);
    }
  }

  void _generate() {
    try {
      final generated = widget.keyService.generateEd25519(
        comment: _name.text.trim(),
        passphrase: _passphrase.text,
      );
      _key.text = generated.privateKeyPem;
      unawaited(
        showPublicKeySheet(
          context: context,
          details: generated.details,
          freshlyGenerated: true,
        ),
      );
    } catch (_) {
      _snack(context.l10n.hostFormGenerateFailed);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _keyError = null;
    });
    final l10n = context.l10n;
    final inspection = await widget.keyService.verify(
      _key.text,
      passphrase: _passphrase.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    final error = switch (inspection.status) {
      SshKeyStatus.needsPassphrase => l10n.keysNeedsPassphrase,
      SshKeyStatus.wrongPassphrase => l10n.keysWrongPassphrase,
      SshKeyStatus.invalid => l10n.hostFormNotPrivateKey,
      _ => null,
    };
    if (error != null) {
      setState(() => _keyError = error);
      return;
    }
    final details = inspection.details;
    final hardware = inspection.status == SshKeyStatus.securityKeyStub;
    final name = _name.text.trim().isNotEmpty
        ? _name.text.trim()
        : (details?.comment.trim().isNotEmpty ?? false)
        ? details!.comment.trim()
        : (details?.algorithm.label ?? l10n.keysTitle);
    Navigator.of(context).pop(
      SavedKey(
        id: widget.initial?.id ?? KeychainController.newId(),
        name: name,
        kind: hardware ? SavedKeyKind.hardwareKey : SavedKeyKind.privateKey,
        privateKey: _key.text.trim(),
        passphrase: _passphrase.text,
        requireApproval: _requireApproval && !hardware,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initial == null ? l10n.keysAdd : l10n.keysEdit),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(l10n.actionSave),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              decoration: InputDecoration(
                labelText: l10n.keysName,
                hintText: l10n.keysNameHint,
                prefixIcon: const Icon(Icons.label_outline_rounded),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            KeySourceActions(
              onImportFile: _importFile,
              onPaste: _paste,
              onGenerate: _generate,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _key,
              decoration: InputDecoration(
                labelText: l10n.hostFormPrivateKey,
                helperText: widget.initial == null ? null : l10n.keysRotateHint,
                helperMaxLines: 3,
                errorText: _keyError,
                errorMaxLines: 2,
                alignLabelWithHint: true,
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Icon(Icons.vpn_key_outlined),
                ),
              ),
              minLines: 5,
              maxLines: 9,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? l10n.hostFormPrivateKeyEmpty
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _passphrase,
              obscureText: !_showPassphrase,
              decoration: InputDecoration(
                labelText: l10n.hostFormKeyPassphraseLabel,
                helperText: l10n.appearanceKeyPassphraseHint,
                helperMaxLines: 2,
                prefixIcon: const Icon(Icons.shield_outlined),
                suffixIcon: IconButton(
                  tooltip: _showPassphrase ? l10n.actionHide : l10n.actionShow,
                  icon: Icon(
                    _showPassphrase
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _showPassphrase = !_showPassphrase),
                ),
              ),
            ),
            if (widget.initial?.kind != SavedKeyKind.hardwareKey) ...[
              const SizedBox(height: 14),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.keysRequireApproval),
                subtitle: Text(l10n.keysRequireApprovalHint),
                value: _requireApproval,
                onChanged: (value) => setState(() => _requireApproval = value),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
