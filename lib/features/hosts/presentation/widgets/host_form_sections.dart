import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/domain/ssh_key.dart';
import 'package:conduit/features/hosts/presentation/widgets/auth_method_picker.dart';
import 'package:conduit/features/hosts/presentation/widgets/hardware_key_list.dart';
import 'package:conduit/features/hosts/presentation/widgets/host_form_chrome.dart';
import 'package:conduit/features/hosts/presentation/widgets/key_source_actions.dart';
import 'package:conduit/features/hosts/presentation/widgets/ssh_key_summary.dart';
import 'package:conduit/features/hosts/presentation/widgets/tag_editor.dart';
import 'package:conduit/features/snippets/domain/terminal_snippet.dart';
import 'package:conduit/features/snippets/presentation/snippet_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class HostConnectionSection extends StatelessWidget {
  const HostConnectionSection({
    required this.nameController,
    required this.hostController,
    required this.portController,
    required this.usernameController,
    required this.requiredValidator,
    required this.portValidator,
    super.key,
  });

  final TextEditingController nameController;
  final TextEditingController hostController;
  final TextEditingController portController;
  final TextEditingController usernameController;
  final FormFieldValidator<String> requiredValidator;
  final FormFieldValidator<String> portValidator;

  @override
  Widget build(BuildContext context) {
    return HostFormSectionCard(
      icon: Icons.dns_rounded,
      title: 'Connection',
      caption: 'Where to reach this machine.',
      children: [
        TextFormField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Display name',
            hintText: 'production-edge-01',
            prefixIcon: Icon(Icons.label_important_outline_rounded),
          ),
          textInputAction: TextInputAction.next,
          validator: requiredValidator,
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: TextFormField(
                controller: hostController,
                decoration: const InputDecoration(
                  labelText: 'Host or IP',
                  hintText: 'edge.example.com',
                  prefixIcon: Icon(Icons.public_rounded),
                ),
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.next,
                validator: requiredValidator,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                controller: portController,
                decoration: const InputDecoration(labelText: 'Port'),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.next,
                validator: portValidator,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: usernameController,
          decoration: const InputDecoration(
            labelText: 'Username',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
          textInputAction: TextInputAction.next,
        ),
      ],
    );
  }
}

class HostAuthenticationSection extends StatelessWidget {
  const HostAuthenticationSection({
    required this.authMethod,
    required this.passwordController,
    required this.privateKeyController,
    required this.passphraseController,
    required this.showPassword,
    required this.showPassphrase,
    required this.forwardAgent,
    required this.externalAuthOfferKey,
    required this.keyInspection,
    required this.hardwareKeys,
    required this.hardwareKeyInspections,
    required this.hardwareKeysError,
    required this.requiredValidator,
    required this.keyMaterialValidator,
    required this.onAuthMethodChanged,
    required this.onTogglePasswordVisibility,
    required this.onTogglePassphraseVisibility,
    required this.onPasteKey,
    required this.onImportKeyFile,
    required this.onGenerateKey,
    required this.onViewPublicKey,
    required this.onAddHardwareKey,
    required this.onRenameHardwareKey,
    required this.onRemoveHardwareKey,
    required this.onViewHardwareKeyPublicKey,
    required this.onForwardAgentChanged,
    required this.onExternalAuthOfferKeyChanged,
    super.key,
  });

  final SshAuthMethod authMethod;
  final TextEditingController passwordController;
  final TextEditingController privateKeyController;
  final TextEditingController passphraseController;
  final bool showPassword;
  final bool showPassphrase;
  final bool forwardAgent;
  final bool externalAuthOfferKey;
  final SshKeyInspection? keyInspection;
  final List<HardwareKeyEntry> hardwareKeys;
  final Map<String, SshKeyInspection> hardwareKeyInspections;
  final String? hardwareKeysError;
  final FormFieldValidator<String> requiredValidator;
  final FormFieldValidator<String> keyMaterialValidator;
  final ValueChanged<SshAuthMethod> onAuthMethodChanged;
  final VoidCallback onTogglePasswordVisibility;
  final VoidCallback onTogglePassphraseVisibility;
  final VoidCallback onPasteKey;
  final VoidCallback onImportKeyFile;
  final VoidCallback onGenerateKey;
  final VoidCallback onViewPublicKey;
  final VoidCallback onAddHardwareKey;
  final ValueChanged<HardwareKeyEntry> onRenameHardwareKey;
  final ValueChanged<HardwareKeyEntry> onRemoveHardwareKey;
  final ValueChanged<HardwareKeyEntry> onViewHardwareKeyPublicKey;
  final ValueChanged<bool> onForwardAgentChanged;
  final ValueChanged<bool> onExternalAuthOfferKeyChanged;

  @override
  Widget build(BuildContext context) {
    return HostFormSectionCard(
      icon: Icons.lock_outline_rounded,
      title: 'Authentication',
      caption: 'Credentials are stored in platform secure storage.',
      children: [
        AuthMethodPicker(value: authMethod, onChanged: onAuthMethodChanged),
        const SizedBox(height: 14),
        if (authMethod == SshAuthMethod.external) ...[
          AuthExplainer(method: authMethod),
          const SizedBox(height: 10),
          Material(
            color: Colors.transparent,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Offer temporary public key'),
              subtitle: const Text(
                'Helps servers that authenticate externally but still expect '
                'a public-key login attempt.',
              ),
              value: externalAuthOfferKey,
              onChanged: onExternalAuthOfferKeyChanged,
            ),
          ),
        ],
        if (authMethod == SshAuthMethod.password)
          TextFormField(
            controller: passwordController,
            decoration: InputDecoration(
              labelText: 'Password',
              helperText: 'Use this for password-only SSH login.',
              helperMaxLines: 2,
              prefixIcon: const Icon(Icons.key_outlined),
              suffixIcon: IconButton(
                tooltip: showPassword ? 'Hide' : 'Show',
                icon: Icon(
                  showPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: onTogglePasswordVisibility,
              ),
            ),
            obscureText: !showPassword,
            validator: authMethod == SshAuthMethod.password
                ? requiredValidator
                : null,
          ),
        if (authMethod == SshAuthMethod.hardwareKey) ...[
          AuthExplainer(method: authMethod),
          const SizedBox(height: 16),
          HardwareKeyList(
            entries: hardwareKeys,
            inspections: hardwareKeyInspections,
            errorText: hardwareKeysError,
            onAdd: onAddHardwareKey,
            onRename: onRenameHardwareKey,
            onRemove: onRemoveHardwareKey,
            onViewPublicKey: onViewHardwareKeyPublicKey,
          ),
        ],
        if (authMethod == SshAuthMethod.privateKey) ...[
          AuthExplainer(method: authMethod),
          const SizedBox(height: 16),
          KeySourceActions(
            onImportFile: onImportKeyFile,
            onPaste: onPasteKey,
            onGenerate: onGenerateKey,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: privateKeyController,
            decoration: const InputDecoration(
              labelText: 'Private key',
              helperText: 'Import, paste, or generate a key.',
              helperMaxLines: 2,
              alignLabelWithHint: true,
              prefixIcon: Padding(
                padding: EdgeInsets.only(top: 12),
                child: Icon(Icons.vpn_key_outlined),
              ),
            ),
            minLines: 5,
            maxLines: 9,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
            validator: keyMaterialValidator,
          ),
          if (keyInspection != null) ...[
            const SizedBox(height: 12),
            SshKeySummary(
              inspection: keyInspection!,
              onViewPublicKey: onViewPublicKey,
            ),
          ],
          const SizedBox(height: 16),
          TextFormField(
            controller: passphraseController,
            decoration: InputDecoration(
              labelText: 'Key passphrase',
              helperText: 'Leave empty for an unencrypted key.',
              helperMaxLines: 2,
              prefixIcon: const Icon(Icons.shield_outlined),
              suffixIcon: IconButton(
                tooltip: showPassphrase ? 'Hide' : 'Show',
                icon: Icon(
                  showPassphrase
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: onTogglePassphraseVisibility,
              ),
            ),
            obscureText: !showPassphrase,
          ),
        ],
        if (authMethod == SshAuthMethod.privateKey ||
            authMethod == SshAuthMethod.hardwareKey) ...[
          const SizedBox(height: 16),
          TextFormField(
            controller: passwordController,
            decoration: InputDecoration(
              labelText: 'Password after key (optional)',
              helperText:
                  'Only sent if the server also requires a password after '
                  'the key, e.g. AuthenticationMethods publickey,password. '
                  'Leave empty to be asked when connecting.',
              helperMaxLines: 3,
              prefixIcon: const Icon(Icons.password_rounded),
              suffixIcon: IconButton(
                tooltip: showPassword ? 'Hide' : 'Show',
                icon: Icon(
                  showPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: onTogglePasswordVisibility,
              ),
            ),
            obscureText: !showPassword,
          ),
          const SizedBox(height: 10),
          Material(
            color: Colors.transparent,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Forward SSH agent'),
              subtitle: const Text(
                'Let hosts you connect to use this key to authenticate '
                'onward. Hardware keys prompt for a touch on each use.',
              ),
              value: forwardAgent,
              onChanged: onForwardAgentChanged,
            ),
          ),
        ],
      ],
    );
  }
}

class HostAdvancedSection extends StatelessWidget {
  const HostAdvancedSection({
    required this.tags,
    required this.tagController,
    required this.tagFocusNode,
    required this.timeoutController,
    required this.moshLocaleController,
    required this.moshPortsController,
    required this.tmuxSessionNameController,
    required this.tmuxStartDirectoryController,
    required this.uploadDirectoryController,
    required this.useMosh,
    required this.predictiveEchoEnabled,
    required this.startTmuxOnConnect,
    required this.tmuxPrefixKey,
    required this.uploadCleanupDays,
    required this.snippets,
    required this.connectSnippetId,
    required this.timeoutValidator,
    required this.moshPortsValidator,
    required this.onAddTag,
    required this.onRemoveTag,
    required this.onUseMoshChanged,
    required this.onPredictiveEchoChanged,
    required this.onStartTmuxOnConnectChanged,
    required this.onTmuxPrefixKeyChanged,
    required this.onUploadCleanupDaysChanged,
    required this.onSnippetsChanged,
    required this.onConnectSnippetChanged,
    super.key,
  });

  final List<String> tags;
  final TextEditingController tagController;
  final FocusNode tagFocusNode;
  final TextEditingController timeoutController;
  final TextEditingController moshLocaleController;
  final TextEditingController moshPortsController;
  final TextEditingController tmuxSessionNameController;
  final TextEditingController tmuxStartDirectoryController;
  final TextEditingController uploadDirectoryController;
  final bool useMosh;
  final bool predictiveEchoEnabled;
  final bool startTmuxOnConnect;
  final TmuxPrefixKey tmuxPrefixKey;
  final int? uploadCleanupDays;
  final List<TerminalSnippet> snippets;
  final String connectSnippetId;
  final FormFieldValidator<String> timeoutValidator;
  final FormFieldValidator<String> moshPortsValidator;
  final ValueChanged<String> onAddTag;
  final ValueChanged<String> onRemoveTag;
  final ValueChanged<bool> onUseMoshChanged;
  final ValueChanged<bool> onPredictiveEchoChanged;
  final ValueChanged<bool> onStartTmuxOnConnectChanged;
  final ValueChanged<TmuxPrefixKey> onTmuxPrefixKeyChanged;
  final ValueChanged<int?> onUploadCleanupDaysChanged;
  final ValueChanged<List<TerminalSnippet>> onSnippetsChanged;
  final ValueChanged<String> onConnectSnippetChanged;

  @override
  Widget build(BuildContext context) {
    return HostFormSectionCard(
      icon: Icons.tune_rounded,
      title: 'Advanced',
      caption: 'Optional tagging and connection timing.',
      children: [
        TagEditor(
          tags: tags,
          controller: tagController,
          focusNode: tagFocusNode,
          onAdd: onAddTag,
          onRemove: onRemoveTag,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: timeoutController,
          decoration: const InputDecoration(
            labelText: 'Connection timeout',
            suffixText: 'sec',
            prefixIcon: Icon(Icons.timer_outlined),
          ),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          validator: timeoutValidator,
        ),
        const SizedBox(height: 4),
        Material(
          color: Colors.transparent,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Connect with Mosh'),
            subtitle: const Text(
              'Roaming UDP session over SSH. Requires mosh-server on the '
              'host and open UDP ports.',
            ),
            value: useMosh,
            onChanged: onUseMoshChanged,
          ),
        ),
        if (useMosh) ...[
          const SizedBox(height: 16),
          TextFormField(
            controller: moshLocaleController,
            decoration: const InputDecoration(
              labelText: 'Mosh locale',
              helperText: 'Must be a UTF-8 locale installed on the host.',
              helperMaxLines: 2,
              prefixIcon: Icon(Icons.language_outlined),
            ),
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: moshPortsController,
            decoration: const InputDecoration(
              labelText: 'Mosh UDP ports',
              helperText:
                  'Port or range like 60000:61000. Empty uses 60001:60999.',
              helperMaxLines: 2,
              errorMaxLines: 2,
              prefixIcon: Icon(Icons.settings_ethernet_rounded),
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9:]')),
            ],
            validator: moshPortsValidator,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          Material(
            color: Colors.transparent,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Predictive echo (experimental)'),
              subtitle: const Text(
                'Show local input previews on laggy Mosh sessions.',
              ),
              value: predictiveEchoEnabled,
              onChanged: onPredictiveEchoChanged,
            ),
          ),
        ],
        const SizedBox(height: 16),
        Material(
          color: Colors.transparent,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Start tmux on connect'),
            subtitle: const Text(
              'Attach to the named tmux session, or create it if needed.',
            ),
            value: startTmuxOnConnect,
            onChanged: onStartTmuxOnConnectChanged,
          ),
        ),
        if (startTmuxOnConnect) ...[
          const SizedBox(height: 16),
          TextFormField(
            controller: tmuxSessionNameController,
            decoration: const InputDecoration(
              labelText: 'Tmux session name',
              hintText: defaultTmuxSessionName,
              helperText: 'Conduit attaches to this session, or creates it.',
              helperMaxLines: 2,
              prefixIcon: Icon(Icons.view_stream_outlined),
            ),
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: tmuxStartDirectoryController,
            decoration: const InputDecoration(
              labelText: 'Tmux start directory',
              hintText: '~/projects',
              helperText:
                  'Used when a new tmux session is created. An existing tmux '
                  'session keeps its directory.',
              helperMaxLines: 2,
              prefixIcon: Icon(Icons.folder_outlined),
            ),
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.next,
          ),
        ],
        const SizedBox(height: 12),
        DropdownButtonFormField<TmuxPrefixKey>(
          initialValue: tmuxPrefixKey,
          decoration: const InputDecoration(
            labelText: 'Tmux prefix',
            helperText: 'Used by the Tmux and Tmux+ key-row buttons.',
            helperMaxLines: 2,
            prefixIcon: Icon(Icons.keyboard_command_key_rounded),
          ),
          items: [
            for (final key in TmuxPrefixKey.values)
              DropdownMenuItem(value: key, child: Text(key.label)),
          ],
          onChanged: (value) {
            if (value != null) {
              onTmuxPrefixKeyChanged(value);
            }
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: uploadDirectoryController,
          decoration: const InputDecoration(
            labelText: 'Upload directory',
            hintText: '~/.conduit/uploads',
            helperText:
                'Where the key-row Upload key stores phone files. Empty uses '
                '~/.conduit/uploads with one folder per day.',
            helperMaxLines: 3,
            prefixIcon: Icon(Icons.drive_folder_upload_outlined),
          ),
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int?>(
          initialValue: uploadCleanupDays,
          decoration: const InputDecoration(
            labelText: 'Delete my uploads after',
            helperText:
                'Only files Conduit itself uploaded are ever deleted, on the '
                'next upload to this machine.',
            helperMaxLines: 3,
            prefixIcon: Icon(Icons.auto_delete_outlined),
          ),
          items: const [
            DropdownMenuItem<int?>(child: Text('Never')),
            DropdownMenuItem<int?>(value: 7, child: Text('7 days')),
            DropdownMenuItem<int?>(value: 30, child: Text('30 days')),
            DropdownMenuItem<int?>(value: 90, child: Text('90 days')),
          ],
          onChanged: onUploadCleanupDaysChanged,
        ),
        const SizedBox(height: 18),
        SnippetListEditor(
          title: 'Host snippets',
          caption:
              'Shown in the Snip key-row menu for this machine. Hidden '
              'snippets are useful for passwords or other secrets.',
          snippets: snippets,
          onChanged: onSnippetsChanged,
          connectSnippetId: connectSnippetId,
          onConnectSnippetChanged: onConnectSnippetChanged,
        ),
      ],
    );
  }
}

class HostBastionSection extends StatelessWidget {
  const HostBastionSection({
    required this.enabled,
    required this.hostController,
    required this.portController,
    required this.usernameController,
    required this.passwordController,
    required this.privateKeyController,
    required this.passphraseController,
    required this.authMethod,
    required this.bastionHostId,
    required this.candidates,
    required this.showPassword,
    required this.showPassphrase,
    required this.requiredValidator,
    required this.portValidator,
    required this.onEnabledChanged,
    required this.onBastionHostChanged,
    required this.onAuthMethodChanged,
    required this.onTogglePasswordVisibility,
    required this.onTogglePassphraseVisibility,
    super.key,
  });

  static const authMethods = [
    SshAuthMethod.password,
    SshAuthMethod.privateKey,
    SshAuthMethod.external,
  ];

  final bool enabled;
  final TextEditingController hostController;
  final TextEditingController portController;
  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final TextEditingController privateKeyController;
  final TextEditingController passphraseController;
  final SshAuthMethod authMethod;
  final String bastionHostId;
  final List<SavedHost> candidates;
  final bool showPassword;
  final bool showPassphrase;
  final FormFieldValidator<String> requiredValidator;
  final FormFieldValidator<String> portValidator;
  final ValueChanged<bool> onEnabledChanged;
  final ValueChanged<String> onBastionHostChanged;
  final ValueChanged<SshAuthMethod> onAuthMethodChanged;
  final VoidCallback onTogglePasswordVisibility;
  final VoidCallback onTogglePassphraseVisibility;

  String _authMethodLabel(SshAuthMethod method) => switch (method) {
    SshAuthMethod.password => 'Password',
    SshAuthMethod.privateKey => 'Private key',
    SshAuthMethod.hardwareKey => 'Hardware key',
    SshAuthMethod.external => 'External / no credentials',
  };

  SavedHost? get _selectedBastion {
    for (final host in candidates) {
      if (host.id == bastionHostId) {
        return host;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return HostFormSectionCard(
      icon: Icons.hub_outlined,
      title: 'SSH bastion',
      caption: 'Optional jump host for this machine, like ssh -J.',
      children: [
        Material(
          color: Colors.transparent,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Connect through a bastion'),
            subtitle: const Text(
              'Reach machines that are only available behind a jump host.',
            ),
            value: enabled,
            onChanged: onEnabledChanged,
          ),
        ),
        if (enabled) ...[
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: bastionHostId,
            decoration: const InputDecoration(
              labelText: 'Bastion source',
              helperText:
                  'Reuse a saved machine, or enter a one-off bastion below.',
              helperMaxLines: 2,
              prefixIcon: Icon(Icons.alt_route_rounded),
            ),
            items: [
              const DropdownMenuItem(
                value: '',
                child: Text('Manual configuration'),
              ),
              for (final host in candidates)
                DropdownMenuItem(
                  value: host.id,
                  child: Text(
                    host.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              if (bastionHostId.isNotEmpty && _selectedBastion == null)
                DropdownMenuItem(
                  value: bastionHostId,
                  child: const Text('Missing machine'),
                ),
            ],
            onChanged: (value) {
              if (value != null) {
                onBastionHostChanged(value);
              }
            },
          ),
          const SizedBox(height: 12),
          if (bastionHostId.isNotEmpty)
            _BastionSourceSummary(
              host: _selectedBastion,
              authMethodLabel: _authMethodLabel,
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: hostController,
                    decoration: const InputDecoration(
                      labelText: 'Bastion host or IP',
                      hintText: 'jump.example.com',
                      prefixIcon: Icon(Icons.public_rounded),
                    ),
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.next,
                    validator: requiredValidator,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: portController,
                    decoration: const InputDecoration(labelText: 'Port'),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textInputAction: TextInputAction.next,
                    validator: portValidator,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: usernameController,
              decoration: const InputDecoration(
                labelText: 'Bastion username',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<SshAuthMethod>(
              initialValue: authMethod,
              decoration: const InputDecoration(
                labelText: 'Bastion authentication',
                prefixIcon: Icon(Icons.lock_outline_rounded),
              ),
              items: [
                for (final method in authMethods)
                  DropdownMenuItem(
                    value: method,
                    child: Text(_authMethodLabel(method)),
                  ),
              ],
              onChanged: (value) {
                if (value != null) {
                  onAuthMethodChanged(value);
                }
              },
            ),
            if (authMethod == SshAuthMethod.password) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: passwordController,
                decoration: InputDecoration(
                  labelText: 'Bastion password',
                  prefixIcon: const Icon(Icons.key_outlined),
                  suffixIcon: IconButton(
                    tooltip: showPassword ? 'Hide' : 'Show',
                    icon: Icon(
                      showPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    onPressed: onTogglePasswordVisibility,
                  ),
                ),
                obscureText: !showPassword,
                validator: requiredValidator,
              ),
            ],
            if (authMethod == SshAuthMethod.privateKey) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: privateKeyController,
                decoration: const InputDecoration(
                  labelText: 'Bastion private key',
                  hintText: '-----BEGIN OPENSSH PRIVATE KEY-----',
                  prefixIcon: Icon(Icons.vpn_key_outlined),
                  alignLabelWithHint: true,
                ),
                minLines: 3,
                maxLines: 6,
                autocorrect: false,
                enableSuggestions: false,
                validator: requiredValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: passphraseController,
                decoration: InputDecoration(
                  labelText: 'Bastion key passphrase',
                  helperText: 'Optional. Leave empty for unencrypted keys.',
                  prefixIcon: const Icon(Icons.password_rounded),
                  suffixIcon: IconButton(
                    tooltip: showPassphrase ? 'Hide' : 'Show',
                    icon: Icon(
                      showPassphrase
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    onPressed: onTogglePassphraseVisibility,
                  ),
                ),
                obscureText: !showPassphrase,
                autocorrect: false,
                enableSuggestions: false,
              ),
            ],
            if (authMethod == SshAuthMethod.external) ...[
              const SizedBox(height: 12),
              Text(
                'The bastion authenticates externally, without a password or '
                'key stored in Conduit.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
          const SizedBox(height: 12),
          Text(
            'Mosh cannot tunnel through a bastion; it needs a direct UDP '
            'path to the host.',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _BastionSourceSummary extends StatelessWidget {
  const _BastionSourceSummary({
    required this.host,
    required this.authMethodLabel,
  });

  final SavedHost? host;
  final String Function(SshAuthMethod) authMethodLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final selected = host;
    if (selected == null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            colorScheme.error.withValues(alpha: 0.08),
            colorScheme.surface,
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colorScheme.error),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 18,
              color: colorScheme.error,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'The selected bastion machine is no longer available. Pick '
                'another machine or switch to manual configuration.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          colorScheme.primary.withValues(alpha: 0.08),
          colorScheme.surface,
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.dns_rounded, size: 18, color: colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selected.name,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  selected.endpoint,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Uses this machine\'s saved connection and '
                  '${authMethodLabel(selected.authMethod).toLowerCase()} '
                  'settings. Its own bastion, Mosh and tmux options are '
                  'ignored.',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
