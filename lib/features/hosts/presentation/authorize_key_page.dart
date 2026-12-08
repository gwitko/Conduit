import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/presentation/hosts_controller.dart';
import 'package:conduit/features/terminal/data/authorized_keys_installer.dart';
import 'package:conduit/features/terminal/data/ssh_error_formatter.dart';
import 'package:conduit/features/terminal/domain/security_key_interaction.dart';
import 'package:conduit/features/terminal/domain/ssh_password_interaction.dart';
import 'package:conduit/features/terminal/presentation/security_key_picker_dialog.dart';
import 'package:conduit/features/terminal/presentation/security_key_pin_dialog.dart';
import 'package:conduit/features/terminal/presentation/ssh_password_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Lets a new device in (#135): its public key, scanned from its QR code or
/// pasted, is added to `authorized_keys` on the chosen machines.
class AuthorizeKeyPage extends StatefulWidget {
  const AuthorizeKeyPage({
    required this.hosts,
    required this.installer,
    super.key,
  });

  final HostsController hosts;
  final AuthorizedKeysInstaller installer;

  @override
  State<AuthorizeKeyPage> createState() => _AuthorizeKeyPageState();
}

sealed class _Status {
  const _Status();
}

class _Running extends _Status {
  const _Running();
}

class _Done extends _Status {
  const _Done(this.result);
  final AuthorizeKeyResult result;
}

class _Failed extends _Status {
  const _Failed(this.message);
  final String message;
}

class _AuthorizeKeyPageState extends State<AuthorizeKeyPage> {
  final _keyController = TextEditingController();
  final _selected = <String>{};
  final _status = <String, _Status>{};
  bool _running = false;

  List<SavedHost> get _machines => [
    for (final host in widget.hosts.hosts)
      if (!host.isLocal) host,
  ];

  String? get _key =>
      AuthorizedKeysInstaller.normalizePublicKey(_keyController.text);

  @override
  void initState() {
    super.initState();
    SecurityKeyInteraction.instance.registerPinPrompt(_promptSecurityKeyPin);
    SshPasswordInteraction.instance.registerPrompt(_promptSshPassword);
    SecurityKeyInteraction.instance.registerSelectionPrompt(
      _promptSecurityKeySelection,
    );
  }

  @override
  void dispose() {
    SecurityKeyInteraction.instance.unregisterPinPrompt(_promptSecurityKeyPin);
    SshPasswordInteraction.instance.unregisterPrompt(_promptSshPassword);
    SecurityKeyInteraction.instance.unregisterSelectionPrompt(
      _promptSecurityKeySelection,
    );
    _keyController.dispose();
    super.dispose();
  }

  Future<String?> _promptSshPassword(SshPasswordPromptRequest request) =>
      mounted ? showSshPasswordDialog(context, request) : Future.value();

  Future<String?> _promptSecurityKeyPin(SecurityKeyPinRequest request) =>
      mounted ? showSecurityKeyPinDialog(context, request) : Future.value();

  Future<int?> _promptSecurityKeySelection(
    SecurityKeySelectionRequest request,
  ) => mounted ? showSecurityKeyPickerDialog(context, request) : Future.value();

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || !mounted) return;
    setState(() => _keyController.text = text.trim());
  }

  /// One machine at a time, so host key and password prompts never overlap.
  Future<void> _authorize() async {
    final key = _key;
    if (key == null) return;
    setState(() {
      _running = true;
      _status.clear();
    });
    for (final host in _machines) {
      if (!_selected.contains(host.id) || !mounted) continue;
      setState(() => _status[host.id] = const _Running());
      _Status status;
      try {
        status = _Done(await widget.installer.install(host, key));
      } on Object catch (error) {
        status = _Failed(describeSshConnectionError(error));
      }
      if (!mounted) return;
      setState(() => _status[host.id] = status);
    }
    if (mounted) setState(() => _running = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final machines = _machines;
    final keyText = _keyController.text.trim();
    final keyError = keyText.isNotEmpty && _key == null
        ? l10n.authorizeKeyInvalid
        : null;
    final canRun = !_running && _key != null && _selected.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.keysAuthorizeTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l10n.authorizeKeyBody,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _keyController,
            minLines: 2,
            maxLines: 5,
            autocorrect: false,
            enableSuggestions: false,
            enabled: !_running,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            decoration: InputDecoration(
              labelText: l10n.authorizeKeyField,
              hintText: 'ssh-ed25519 AAAA… phone',
              errorText: keyError,
              suffixIcon: IconButton(
                tooltip: l10n.actionPaste,
                onPressed: _running ? null : _paste,
                icon: const Icon(Icons.content_paste_rounded),
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              l10n.authorizeKeyMachines,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          ExpressiveGroup(
            children: [
              for (final host in machines)
                CheckboxListTile(
                  value: _selected.contains(host.id),
                  onChanged: _running
                      ? null
                      : (checked) => setState(() {
                          if (checked ?? false) {
                            _selected.add(host.id);
                          } else {
                            _selected.remove(host.id);
                          }
                        }),
                  title: Text(host.name),
                  subtitle: Text(_subtitle(context, host)),
                  secondary: _StatusIcon(status: _status[host.id]),
                ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: canRun ? _authorize : null,
            icon: const Icon(Icons.how_to_reg_rounded),
            label: Text(l10n.authorizeKeyAdd(_selected.length)),
          ),
        ],
      ),
    );
  }

  String _subtitle(BuildContext context, SavedHost host) {
    final l10n = context.l10n;
    return switch (_status[host.id]) {
      _Done(result: AuthorizeKeyResult.added) => l10n.authorizeKeyAdded,
      _Done(result: AuthorizeKeyResult.alreadyPresent) =>
        l10n.authorizeKeyPresent,
      _Failed(:final message) => message,
      _ => host.endpoint,
    };
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.status});

  final _Status? status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: 24,
      child: switch (status) {
        null => const Icon(Icons.dns_outlined),
        _Running() => const Padding(
          padding: EdgeInsets.all(2),
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
        _Done() => Icon(Icons.check_circle_rounded, color: scheme.tertiary),
        _Failed() => Icon(Icons.error_outline_rounded, color: scheme.error),
      },
    );
  }
}
