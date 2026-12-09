import 'dart:async';
import 'dart:typed_data';

import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/features/backup/data/app_backup_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

Future<void> showBackupSheet({
  required BuildContext context,
  required AppBackupService backupService,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _BackupSheet(backupService: backupService),
  );
}

/// Backup and restore as a page, opened from Settings.
class BackupPage extends StatelessWidget {
  const BackupPage({required this.backupService, super.key});

  final AppBackupService backupService;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.backupTitle)),
      body: SingleChildScrollView(
        child: _BackupSheet(backupService: backupService, asPage: true),
      ),
    );
  }
}

class _BackupSheet extends StatefulWidget {
  const _BackupSheet({required this.backupService, this.asPage = false});

  final AppBackupService backupService;

  /// Inside [BackupPage], whose app bar carries the title and back button.
  final bool asPage;

  @override
  State<_BackupSheet> createState() => _BackupSheetState();
}

class _BackupSheetState extends State<_BackupSheet> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return SafeArea(
      top: !widget.asPage,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!widget.asPage)
              Row(
                children: [
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      context.l10n.backupTitle,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  IconButton(
                    tooltip: context.l10n.actionClose,
                    onPressed: _busy ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                context.l10n.backupBody,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 20),
            _BackupActionTile(
              icon: Icons.ios_share_rounded,
              shape: ExpressiveShapeKind.cookie6,
              tone: ExpressiveTone.primary,
              radius: expressiveGroupRadius(0, 3),
              title: context.l10n.backupExportPlain,
              subtitle: context.l10n.backupExportPlainHint,
              onTap: _busy ? null : () => _export(includeSecrets: false),
            ),
            const SizedBox(height: 2),
            _BackupActionTile(
              icon: Icons.enhanced_encryption_rounded,
              shape: ExpressiveShapeKind.clover4,
              tone: ExpressiveTone.tertiary,
              radius: expressiveGroupRadius(1, 3),
              title: context.l10n.backupExportEncrypted,
              subtitle: context.l10n.backupExportEncryptedHint,
              onTap: _busy ? null : () => _export(includeSecrets: true),
            ),
            const SizedBox(height: 2),
            _BackupActionTile(
              icon: Icons.restore_rounded,
              shape: ExpressiveShapeKind.cookie9,
              tone: ExpressiveTone.secondary,
              radius: expressiveGroupRadius(2, 3),
              title: context.l10n.backupImport,
              subtitle: context.l10n.backupImportHint,
              onTap: _busy ? null : _import,
            ),
            if (_busy) ...[
              const SizedBox(height: 20),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _export({required bool includeSecrets}) async {
    final password = includeSecrets ? await _requestNewPassword() : null;
    if (includeSecrets && password == null) {
      return;
    }
    await _run(() async {
      final bytes = await widget.backupService.exportBackup(
        includeSecrets: includeSecrets,
        password: password,
      );
      final path = await FilePicker.saveFile(
        fileName: _backupFileName(includeSecrets: includeSecrets),
        bytes: bytes,
      );
      if (!mounted) return;
      _showMessage(
        path == null
            ? context.l10n.backupExportCancelled
            : context.l10n.backupExported,
      );
    });
  }

  Future<void> _import() async {
    final result = await FilePicker.pickFiles(withData: true);
    final file = result?.files.single;
    final bytes = file?.bytes;
    if (bytes == null) {
      return;
    }
    var password = '';
    await _run(() async {
      while (true) {
        try {
          final imported = await widget.backupService.importBackup(
            Uint8List.fromList(bytes),
            password: password.isEmpty ? null : password,
          );
          if (!mounted) return;
          _showMessage(
            context.l10n.backupImported(
              imported.hostsImported,
              imported.trustedKeysImported,
            ),
          );
          return;
        } on AppBackupException catch (error) {
          if (!error.message.toLowerCase().contains('password')) {
            rethrow;
          }
          if (!mounted) return;
          final nextPassword = await _requestExistingPassword(error.message);
          if (nextPassword == null) {
            if (mounted) {
              _showMessage(context.l10n.backupImportCancelled);
            }
            return;
          }
          password = nextPassword;
        }
      }
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on AppBackupException catch (error) {
      if (mounted) {
        _showMessage(error.message);
      }
    } catch (error) {
      if (mounted) {
        _showMessage(context.l10n.backupFailed('$error'));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<String?> _requestNewPassword() {
    return showDialog<String>(
      context: context,
      builder: (context) => const _BackupPasswordDialog(confirm: true),
    );
  }

  Future<String?> _requestExistingPassword(String message) {
    return showDialog<String>(
      context: context,
      builder: (context) =>
          _BackupPasswordDialog(confirm: false, message: message),
    );
  }

  String _backupFileName({required bool includeSecrets}) {
    final date = DateTime.now().toUtc().toIso8601String().split('T').first;
    final mode = includeSecrets ? 'encrypted' : 'public';
    return 'conduit-$mode-$date.${AppBackupService.fileExtension}';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _BackupActionTile extends StatelessWidget {
  const _BackupActionTile({
    required this.icon,
    required this.shape,
    required this.tone,
    required this.radius,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final ExpressiveShapeKind shape;
  final ExpressiveTone tone;
  final BorderRadius radius;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surfaceContainer,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Opacity(
        opacity: onTap == null ? 0.6 : 1,
        child: ExpressiveTile(
          leading: ShapeAvatar(icon: icon, shape: shape, tone: tone, size: 44),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: colorScheme.onSurfaceVariant,
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}

class _BackupPasswordDialog extends StatefulWidget {
  const _BackupPasswordDialog({required this.confirm, this.message});

  final bool confirm;
  final String? message;

  @override
  State<_BackupPasswordDialog> createState() => _BackupPasswordDialogState();
}

class _BackupPasswordDialogState extends State<_BackupPasswordDialog> {
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.confirm
            ? context.l10n.backupPassword
            : context.l10n.backupEnterPassword,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.message != null) ...[
            Text(widget.message!),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _passwordController,
            obscureText: _obscure,
            autofocus: true,
            decoration: InputDecoration(
              labelText: context.l10n.labelPassword,
              errorText: _error,
              suffixIcon: IconButton(
                tooltip: _obscure
                    ? context.l10n.backupShowPassword
                    : context.l10n.backupHidePassword,
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_rounded,
                ),
              ),
            ),
            onSubmitted: (_) => _submit(),
          ),
          if (widget.confirm) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _confirmationController,
              obscureText: _obscure,
              decoration: InputDecoration(
                labelText: context.l10n.backupConfirmPassword,
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 10),
            Text(
              context.l10n.backupPasswordHint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.actionCancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(context.l10n.actionContinue),
        ),
      ],
    );
  }

  void _submit() {
    final password = _passwordController.text;
    if (widget.confirm) {
      final validation = AppBackupPasswordPolicy.validate(password);
      if (validation != null) {
        setState(() => _error = validation);
        return;
      }
      if (password != _confirmationController.text) {
        setState(() => _error = context.l10n.backupPasswordMismatch);
        return;
      }
    } else if (password.isEmpty) {
      setState(() => _error = context.l10n.backupPasswordRequired);
      return;
    }
    Navigator.of(context).pop(password);
  }
}
