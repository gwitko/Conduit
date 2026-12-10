import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/domain/saved_key.dart';
import 'package:conduit/features/hosts/domain/ssh_key.dart';
import 'package:conduit/features/hosts/domain/tmux_key.dart';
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
      title: context.l10n.hostFormSectionConnection,
      caption: context.l10n.hostFormConnectionHint,
      children: [
        HostFormFields(
          children: [
            TextFormField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: context.l10n.hostFormDisplayName,
                hintText: 'production-edge-01',
                prefixIcon: const Icon(Icons.label_important_outline_rounded),
              ),
              textInputAction: TextInputAction.next,
              validator: requiredValidator,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: hostController,
                    decoration: InputDecoration(
                      labelText: context.l10n.hostFormHost,
                      hintText: 'edge.example.com',
                      prefixIcon: const Icon(Icons.public_rounded),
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
                    decoration: InputDecoration(
                      labelText: context.l10n.hostFormPort,
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textInputAction: TextInputAction.next,
                    validator: portValidator,
                  ),
                ),
              ],
            ),
            TextFormField(
              controller: usernameController,
              decoration: InputDecoration(
                labelText: context.l10n.hostFormUsername,
                prefixIcon: const Icon(Icons.person_outline_rounded),
              ),
              textInputAction: TextInputAction.next,
            ),
          ],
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
    required this.savedKeys,
    required this.selectedKeyIds,
    required this.onToggleSavedKey,
    required this.onSaveToKeys,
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
  final List<SavedKey> savedKeys;
  final List<String> selectedKeyIds;
  final void Function(SavedKey key, bool selected) onToggleSavedKey;
  final VoidCallback? onSaveToKeys;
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
      title: context.l10n.hostFormSectionAuthentication,
      caption: context.l10n.hostFormAuthenticationHint,
      children: [
        Padding(
          padding: const EdgeInsets.all(6),
          child: AuthMethodPicker(
            value: authMethod,
            onChanged: onAuthMethodChanged,
          ),
        ),
        if (authMethod == SshAuthMethod.external) ...[
          HostFormFields(children: [AuthExplainer(method: authMethod)]),
          SwitchListTile(
            title: Text(context.l10n.hostFormOfferTempKey),
            subtitle: Text(context.l10n.hostFormOfferTempKeyHint),
            value: externalAuthOfferKey,
            onChanged: onExternalAuthOfferKeyChanged,
          ),
        ],
        if (authMethod == SshAuthMethod.password)
          HostFormFields(
            children: [
              TextFormField(
                controller: passwordController,
                decoration: InputDecoration(
                  labelText: context.l10n.labelPassword,
                  helperText: context.l10n.authPasswordDetail,
                  helperMaxLines: 2,
                  prefixIcon: const Icon(Icons.key_outlined),
                  suffixIcon: IconButton(
                    tooltip: showPassword
                        ? context.l10n.actionHide
                        : context.l10n.actionShow,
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
            ],
          ),
        if (authMethod == SshAuthMethod.hardwareKey)
          HostFormFields(
            spacing: 16,
            children: [
              AuthExplainer(method: authMethod),
              _SavedKeyPicker(
                keys: [
                  for (final key in savedKeys)
                    if (key.kind == SavedKeyKind.hardwareKey) key,
                ],
                selectedIds: selectedKeyIds,
                onToggle: onToggleSavedKey,
              ),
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
          ),
        if (authMethod == SshAuthMethod.privateKey)
          HostFormFields(
            spacing: 14,
            children: [
              AuthExplainer(method: authMethod),
              _SavedKeyPicker(
                keys: [
                  for (final key in savedKeys)
                    if (key.kind == SavedKeyKind.privateKey) key,
                ],
                selectedIds: selectedKeyIds,
                onToggle: onToggleSavedKey,
              ),
              KeySourceActions(
                onImportFile: onImportKeyFile,
                onPaste: onPasteKey,
                onGenerate: onGenerateKey,
              ),
              TextFormField(
                controller: privateKeyController,
                decoration: InputDecoration(
                  labelText: context.l10n.hostFormPrivateKey,
                  helperText: context.l10n.hostFormPrivateKeyEmpty,
                  helperMaxLines: 2,
                  alignLabelWithHint: true,
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Icon(Icons.vpn_key_outlined),
                  ),
                ),
                minLines: 5,
                maxLines: 9,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
                validator: keyMaterialValidator,
              ),
              if (keyInspection != null)
                SshKeySummary(
                  inspection: keyInspection!,
                  onViewPublicKey: onViewPublicKey,
                ),
              if (onSaveToKeys != null)
                ListenableBuilder(
                  listenable: privateKeyController,
                  builder: (context, _) =>
                      privateKeyController.text.trim().isEmpty
                      ? const SizedBox.shrink()
                      : Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            onPressed: onSaveToKeys,
                            icon: const Icon(Icons.bookmark_add_outlined),
                            label: Text(context.l10n.hostFormSaveToKeys),
                          ),
                        ),
                ),
              TextFormField(
                controller: passphraseController,
                decoration: InputDecoration(
                  labelText: context.l10n.hostFormKeyPassphraseLabel,
                  helperText: context.l10n.appearanceKeyPassphraseHint,
                  helperMaxLines: 2,
                  prefixIcon: const Icon(Icons.shield_outlined),
                  suffixIcon: IconButton(
                    tooltip: showPassphrase
                        ? context.l10n.actionHide
                        : context.l10n.actionShow,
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
          ),
        if (authMethod == SshAuthMethod.privateKey ||
            authMethod == SshAuthMethod.hardwareKey) ...[
          HostFormFields(
            children: [
              TextFormField(
                controller: passwordController,
                decoration: InputDecoration(
                  labelText: context.l10n.hostFormPasswordAfterKey,
                  helperText: context.l10n.hostFormPasswordAfterKeyHint,
                  helperMaxLines: 3,
                  prefixIcon: const Icon(Icons.password_rounded),
                  suffixIcon: IconButton(
                    tooltip: showPassword
                        ? context.l10n.actionHide
                        : context.l10n.actionShow,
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
            ],
          ),
          SwitchListTile(
            title: Text(context.l10n.hostFormForwardAgent),
            subtitle: Text(context.l10n.hostFormForwardAgentHint),
            value: forwardAgent,
            onChanged: onForwardAgentChanged,
          ),
        ],
      ],
    );
  }
}

/// Chips for the keychain keys a machine can use (#158).
class _SavedKeyPicker extends StatelessWidget {
  const _SavedKeyPicker({
    required this.keys,
    required this.selectedIds,
    required this.onToggle,
  });

  final List<SavedKey> keys;
  final List<String> selectedIds;
  final void Function(SavedKey key, bool selected) onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.hostFormSavedKeys, style: theme.textTheme.titleSmall),
        const SizedBox(height: 2),
        Text(
          keys.isEmpty
              ? l10n.hostFormSavedKeysNone
              : l10n.hostFormSavedKeysHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (keys.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final key in keys)
                FilterChip(
                  avatar: Icon(
                    key.kind == SavedKeyKind.hardwareKey
                        ? Icons.security_rounded
                        : Icons.vpn_key_outlined,
                    size: 18,
                  ),
                  label: Text(key.name),
                  selected: selectedIds.contains(key.id),
                  onSelected: (selected) => onToggle(key, selected),
                ),
            ],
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
    required this.moshCommandController,
    required this.portForwardsController,
    required this.wakeOnLanController,
    required this.wakeOnLanValidator,
    required this.portForwardsValidator,
    required this.tmuxSessionNameController,
    required this.tmuxStartDirectoryController,
    required this.tmuxCustomPrefixController,
    required this.uploadDirectoryController,
    required this.sftpOnly,
    required this.sftpStartDirectoryController,
    required this.useMosh,
    required this.predictiveEchoEnabled,
    required this.startTmuxOnConnect,
    required this.sessionManager,
    required this.tmuxPrefixKey,
    required this.uploadCleanupDays,
    required this.snippets,
    required this.connectSnippetId,
    required this.timeoutValidator,
    required this.moshPortsValidator,
    required this.onAddTag,
    required this.onRemoveTag,
    required this.onSftpOnlyChanged,
    required this.onUseMoshChanged,
    required this.onPredictiveEchoChanged,
    required this.onStartTmuxOnConnectChanged,
    required this.onSessionManagerChanged,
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
  final TextEditingController moshCommandController;
  final TextEditingController portForwardsController;
  final TextEditingController wakeOnLanController;
  final FormFieldValidator<String> wakeOnLanValidator;
  final FormFieldValidator<String> portForwardsValidator;
  final TextEditingController tmuxSessionNameController;
  final TextEditingController tmuxStartDirectoryController;
  final TextEditingController tmuxCustomPrefixController;
  final TextEditingController uploadDirectoryController;
  final bool sftpOnly;
  final TextEditingController sftpStartDirectoryController;
  final bool useMosh;
  final bool predictiveEchoEnabled;
  final bool startTmuxOnConnect;
  final SessionManager sessionManager;
  final TmuxPrefixKey tmuxPrefixKey;
  final int? uploadCleanupDays;
  final List<TerminalSnippet> snippets;
  final String connectSnippetId;
  final FormFieldValidator<String> timeoutValidator;
  final FormFieldValidator<String> moshPortsValidator;
  final ValueChanged<String> onAddTag;
  final ValueChanged<String> onRemoveTag;
  final ValueChanged<bool> onSftpOnlyChanged;
  final ValueChanged<bool> onUseMoshChanged;
  final ValueChanged<bool> onPredictiveEchoChanged;
  final ValueChanged<bool> onStartTmuxOnConnectChanged;
  final ValueChanged<SessionManager> onSessionManagerChanged;
  final ValueChanged<TmuxPrefixKey> onTmuxPrefixKeyChanged;
  final ValueChanged<int?> onUploadCleanupDaysChanged;
  final ValueChanged<List<TerminalSnippet>> onSnippetsChanged;
  final ValueChanged<String> onConnectSnippetChanged;

  @override
  Widget build(BuildContext context) {
    return HostFormSectionCard(
      icon: Icons.tune_rounded,
      title: context.l10n.hostFormSectionAdvanced,
      caption: context.l10n.hostFormAdvancedHint,
      children: [
        HostFormFields(
          children: [
            TagEditor(
              tags: tags,
              controller: tagController,
              focusNode: tagFocusNode,
              onAdd: onAddTag,
              onRemove: onRemoveTag,
            ),
            TextFormField(
              controller: timeoutController,
              decoration: InputDecoration(
                labelText: context.l10n.hostFormConnectionTimeout,
                suffixText: 'sec',
                prefixIcon: const Icon(Icons.timer_outlined),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: timeoutValidator,
            ),
            TextFormField(
              controller: wakeOnLanController,
              decoration: InputDecoration(
                labelText: context.l10n.hostFormWakeOnLan,
                hintText: 'aa:bb:cc:dd:ee:ff',
                helperText: context.l10n.hostFormWakeOnLanHint,
                helperMaxLines: 4,
                errorMaxLines: 2,
                prefixIcon: const Icon(Icons.power_settings_new_rounded),
              ),
              validator: wakeOnLanValidator,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.visiblePassword,
              textInputAction: TextInputAction.next,
            ),
          ],
        ),
        SwitchListTile(
          title: Text(context.l10n.hostFormSftpOnly),
          subtitle: Text(context.l10n.hostFormSftpOnlyHint),
          value: sftpOnly,
          onChanged: onSftpOnlyChanged,
        ),
        TextFormField(
          controller: sftpStartDirectoryController,
          decoration: InputDecoration(
            labelText: context.l10n.hostFormSftpStartDirectory,
            hintText: '/incoming',
            helperText: context.l10n.hostFormSftpStartDirectoryHint,
            helperMaxLines: 4,
            prefixIcon: const Icon(Icons.folder_outlined),
          ),
          autocorrect: false,
          enableSuggestions: false,
          validator: (value) =>
              value != null &&
                  value.trim().isNotEmpty &&
                  !value.trim().startsWith('/')
              ? context.l10n.hostFormSftpStartDirectoryError
              : null,
        ),
        if (!sftpOnly) ...[
          SwitchListTile(
            title: Text(context.l10n.hostFormConnectWithMosh),
            subtitle: Text(context.l10n.hostFormConnectWithMoshHint),
            value: useMosh,
            onChanged: onUseMoshChanged,
          ),
          if (useMosh) ...[
            HostFormFields(
              spacing: 16,
              children: [
                TextFormField(
                  controller: moshLocaleController,
                  decoration: InputDecoration(
                    labelText: context.l10n.hostFormMoshLocale,
                    helperText: context.l10n.hostFormMoshLocaleHint,
                    helperMaxLines: 2,
                    prefixIcon: const Icon(Icons.language_outlined),
                  ),
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.next,
                ),
                TextFormField(
                  controller: moshPortsController,
                  decoration: InputDecoration(
                    labelText: context.l10n.hostFormMoshPorts,
                    helperText: context.l10n.hostFormMoshPortsHint,
                    helperMaxLines: 2,
                    errorMaxLines: 2,
                    prefixIcon: const Icon(Icons.settings_ethernet_rounded),
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9:]')),
                  ],
                  validator: moshPortsValidator,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.next,
                ),
                TextFormField(
                  controller: moshCommandController,
                  decoration: InputDecoration(
                    labelText: context.l10n.hostFormMoshCommand,
                    hintText: 'mosh-server new -s -p 60001:60005',
                    helperText: context.l10n.hostFormMoshCommandHint,
                    helperMaxLines: 3,
                    prefixIcon: const Icon(Icons.terminal_rounded),
                  ),
                  style: const TextStyle(fontFamily: 'monospace'),
                  minLines: 1,
                  maxLines: 3,
                  autocorrect: false,
                  enableSuggestions: false,
                  keyboardType: TextInputType.visiblePassword,
                ),
              ],
            ),
            SwitchListTile(
              title: Text(context.l10n.hostFormPredictiveEcho),
              subtitle: Text(context.l10n.hostFormPredictiveEchoHint),
              value: predictiveEchoEnabled,
              onChanged: onPredictiveEchoChanged,
            ),
          ],
          HostFormFields(
            children: [
              TextFormField(
                controller: portForwardsController,
                decoration: InputDecoration(
                  labelText: context.l10n.hostFormPortForwards,
                  hintText: 'L 8080:localhost:80\nD 1080',
                  helperText: context.l10n.hostFormPortForwardsHint,
                  helperMaxLines: 6,
                  errorMaxLines: 3,
                  prefixIcon: const Icon(Icons.swap_horiz_rounded),
                ),
                style: const TextStyle(fontFamily: 'monospace'),
                minLines: 1,
                maxLines: 6,
                validator: portForwardsValidator,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.multiline,
              ),
            ],
          ),
          SwitchListTile(
            title: Text(context.l10n.hostFormStartTmux),
            subtitle: Text(context.l10n.appearanceTmuxSessionHint),
            value: startTmuxOnConnect,
            onChanged: onStartTmuxOnConnectChanged,
          ),
          if (startTmuxOnConnect)
            HostFormFields(
              spacing: 16,
              children: [
                SegmentedButton<SessionManager>(
                  segments: [
                    for (final manager in SessionManager.values)
                      ButtonSegment(value: manager, label: Text(manager.label)),
                  ],
                  selected: {sessionManager},
                  showSelectedIcon: false,
                  onSelectionChanged: (selected) =>
                      onSessionManagerChanged(selected.single),
                ),
                TextFormField(
                  controller: tmuxSessionNameController,
                  decoration: InputDecoration(
                    labelText: context.l10n.hostFormTmuxSession,
                    // Herdr falls back to its own default session.
                    hintText: sessionManager == SessionManager.herdr
                        ? 'default'
                        : defaultTmuxSessionName,
                    helperText: context.l10n.appearanceTmuxAutostart,
                    helperMaxLines: 2,
                    prefixIcon: const Icon(Icons.view_stream_outlined),
                  ),
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.next,
                ),
                TextFormField(
                  controller: tmuxStartDirectoryController,
                  decoration: InputDecoration(
                    labelText: context.l10n.hostFormTmuxDirectory,
                    hintText: '~/projects',
                    helperText: context.l10n.hostFormTmuxDirectoryHint,
                    helperMaxLines: 2,
                    prefixIcon: const Icon(Icons.folder_outlined),
                  ),
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.next,
                ),
              ],
            ),
          HostFormFields(
            children: [
              DropdownButtonFormField<TmuxPrefixKey>(
                initialValue: tmuxPrefixKey,
                decoration: InputDecoration(
                  labelText: context.l10n.hostFormTmuxPrefix,
                  helperText: context.l10n.appearanceTmuxPrefixHint,
                  helperMaxLines: 2,
                  prefixIcon: const Icon(Icons.keyboard_command_key_rounded),
                ),
                items: [
                  for (final key in TmuxPrefixKey.values)
                    DropdownMenuItem(
                      value: key,
                      child: Text(
                        key == TmuxPrefixKey.custom
                            ? context.l10n.hostFormTmuxPrefixCustom
                            : key.label,
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    onTmuxPrefixKeyChanged(value);
                  }
                },
              ),
              if (tmuxPrefixKey == TmuxPrefixKey.custom)
                TextFormField(
                  controller: tmuxCustomPrefixController,
                  decoration: InputDecoration(
                    labelText: context.l10n.hostFormTmuxCustomPrefix,
                    hintText: 'C-Space',
                    helperText: context.l10n.hostFormTmuxCustomPrefixHint,
                    helperMaxLines: 2,
                    prefixIcon: const Icon(Icons.keyboard_command_key_rounded),
                  ),
                  autocorrect: false,
                  enableSuggestions: false,
                  validator: (value) => tmuxKeyBytes(value ?? '') == null
                      ? context.l10n.hostFormTmuxCustomPrefixError
                      : null,
                ),
            ],
          ),
          HostFormFields(
            spacing: 16,
            children: [
              TextFormField(
                controller: uploadDirectoryController,
                decoration: InputDecoration(
                  labelText: context.l10n.hostFormUploadDirectory,
                  hintText: '~/.conduit/uploads',
                  helperText: context.l10n.hostFormUploadDirectoryHint,
                  helperMaxLines: 3,
                  prefixIcon: const Icon(Icons.drive_folder_upload_outlined),
                ),
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.next,
              ),
              DropdownButtonFormField<int?>(
                initialValue: uploadCleanupDays,
                decoration: InputDecoration(
                  labelText: context.l10n.hostFormUploadCleanup,
                  helperText: context.l10n.hostFormUploadCleanupHint,
                  helperMaxLines: 3,
                  prefixIcon: const Icon(Icons.auto_delete_outlined),
                ),
                items: [
                  DropdownMenuItem<int?>(
                    child: Text(context.l10n.hostFormUploadCleanupNever),
                  ),
                  for (final days in const [7, 30, 90])
                    DropdownMenuItem<int?>(
                      value: days,
                      child: Text(context.l10n.hostFormUploadCleanupDays(days)),
                    ),
                ],
                onChanged: onUploadCleanupDaysChanged,
              ),
            ],
          ),
          HostFormFields(
            children: [
              SnippetListEditor(
                title: context.l10n.hostFormHostSnippets,
                caption: context.l10n.hostFormHostSnippetsHint,
                snippets: snippets,
                onChanged: onSnippetsChanged,
                connectSnippetId: connectSnippetId,
                onConnectSnippetChanged: onConnectSnippetChanged,
              ),
            ],
          ),
        ],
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
      title: context.l10n.bastionTitle,
      caption: context.l10n.bastionCaption,
      children: [
        SwitchListTile(
          title: Text(context.l10n.bastionEnable),
          subtitle: Text(context.l10n.bastionEnableHint),
          value: enabled,
          onChanged: onEnabledChanged,
        ),
        if (enabled)
          HostFormFields(
            children: [
              DropdownButtonFormField<String>(
                initialValue: bastionHostId,
                decoration: InputDecoration(
                  labelText: context.l10n.bastionSource,
                  helperText: context.l10n.bastionSourceHint,
                  helperMaxLines: 2,
                  prefixIcon: const Icon(Icons.alt_route_rounded),
                ),
                items: [
                  DropdownMenuItem(
                    value: '',
                    child: Text(context.l10n.bastionManual),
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
                      child: Text(context.l10n.bastionMissing),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    onBastionHostChanged(value);
                  }
                },
              ),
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
                        decoration: InputDecoration(
                          labelText: context.l10n.bastionHost,
                          hintText: 'jump.example.com',
                          prefixIcon: const Icon(Icons.public_rounded),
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
                        decoration: InputDecoration(
                          labelText: context.l10n.hostFormPort,
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        textInputAction: TextInputAction.next,
                        validator: portValidator,
                      ),
                    ),
                  ],
                ),
                TextFormField(
                  controller: usernameController,
                  decoration: InputDecoration(
                    labelText: context.l10n.bastionUsername,
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                  ),
                  textInputAction: TextInputAction.next,
                ),
                DropdownButtonFormField<SshAuthMethod>(
                  initialValue: authMethod,
                  decoration: InputDecoration(
                    labelText: context.l10n.bastionAuth,
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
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
                  TextFormField(
                    controller: passwordController,
                    decoration: InputDecoration(
                      labelText: context.l10n.bastionPassword,
                      prefixIcon: const Icon(Icons.key_outlined),
                      suffixIcon: IconButton(
                        tooltip: showPassword
                            ? context.l10n.actionHide
                            : context.l10n.actionShow,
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
                ],
                if (authMethod == SshAuthMethod.privateKey) ...[
                  TextFormField(
                    controller: privateKeyController,
                    decoration: InputDecoration(
                      labelText: context.l10n.bastionPrivateKey,
                      hintText: '-----BEGIN OPENSSH PRIVATE KEY-----',
                      prefixIcon: const Icon(Icons.vpn_key_outlined),
                      alignLabelWithHint: true,
                    ),
                    minLines: 3,
                    maxLines: 6,
                    autocorrect: false,
                    enableSuggestions: false,
                    validator: requiredValidator,
                  ),
                  TextFormField(
                    controller: passphraseController,
                    decoration: InputDecoration(
                      labelText: context.l10n.bastionPassphrase,
                      helperText: context.l10n.bastionPassphraseHint,
                      prefixIcon: const Icon(Icons.password_rounded),
                      suffixIcon: IconButton(
                        tooltip: showPassphrase
                            ? context.l10n.actionHide
                            : context.l10n.actionShow,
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
                  Text(
                    'The bastion authenticates externally, without a password or '
                    'key stored in Conduit.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
              Text(
                'Mosh cannot tunnel through a bastion; it needs a direct UDP '
                'path to the host.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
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
      return const HostFormNotice(
        icon: Icons.error_outline_rounded,
        tone: ExpressiveTone.error,
        message:
            'The selected bastion machine is no longer available. Pick '
            'another machine or switch to manual configuration.',
      );
    }

    return Material(
      color: colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(ExpressiveRadii.large),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ShapeAvatar(
              icon: Icons.dns_rounded,
              size: 40,
              shape: ExpressiveShapeKind.cookie4,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(selected.name, style: theme.textTheme.titleMedium),
                  Text(
                    selected.endpoint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Uses this machine\'s saved connection and '
                    '${authMethodLabel(selected.authMethod).toLowerCase()} '
                    'settings. Its own bastion, Mosh and tmux options are '
                    'ignored.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
