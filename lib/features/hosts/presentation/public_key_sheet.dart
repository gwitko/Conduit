import 'dart:convert';

import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/core/presentation/system_navigation_insets.dart';
import 'package:conduit/core/qr/qr_code_view.dart';
import 'package:conduit/core/theme/app_theme.dart';
import 'package:conduit/features/hosts/domain/ssh_key.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<void> showPublicKeySheet({
  required BuildContext context,
  required SshKeyDetails details,
  bool freshlyGenerated = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemUiOverlayStyle(Theme.of(context).brightness),
      child: _PublicKeySheet(
        details: details,
        freshlyGenerated: freshlyGenerated,
      ),
    ),
  );
}

class _PublicKeySheet extends StatelessWidget {
  const _PublicKeySheet({
    required this.details,
    required this.freshlyGenerated,
  });

  final SshKeyDetails details;
  final bool freshlyGenerated;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.62,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return SafeArea(
          bottom: shouldApplyBottomSafeArea(context),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
            children: [
              Row(
                children: [
                  ShapeAvatar(
                    icon: freshlyGenerated
                        ? Icons.auto_awesome_rounded
                        : Icons.key_rounded,
                    shape: ExpressiveShapeKind.clover4,
                    tone: ExpressiveTone.tertiary,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      freshlyGenerated
                          ? context.l10n.publicKeyCreatedTitle
                          : context.l10n.publicKeyTitle,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                freshlyGenerated
                    ? context.l10n.publicKeyCreatedBody(details.algorithm.label)
                    : context.l10n.publicKeyInstructions,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              _PublicKeyBox(publicKey: details.publicKeyOpenSsh),
              const SizedBox(height: 10),
              Text(
                details.fingerprintSha256,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _copy(context),
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: Text(context.l10n.actionCopy),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => _save(context),
                      icon: const Icon(Icons.save_alt_rounded, size: 18),
                      label: Text(context.l10n.publicKeySave),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Center(
                child: TextButton.icon(
                  onPressed: () => _showQr(context),
                  icon: const Icon(Icons.qr_code_2_rounded),
                  label: Text(context.l10n.publicKeyShowQr),
                ),
              ),
              if (freshlyGenerated) ...[
                const SizedBox(height: 16),
                _PrivateKeyNote(),
              ],
            ],
          ),
        );
      },
    );
  }

  /// The key as a QR code, for another device to scan (#135).
  Future<void> _showQr(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.publicKeyTitle),
        content: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(ExpressiveRadii.medium),
                child: QrCodeView(data: details.publicKeyOpenSsh),
              ),
              const SizedBox(height: 16),
              Text(context.l10n.publicKeyQrHint),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.actionDone),
          ),
        ],
      ),
    );
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: details.publicKeyOpenSsh));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.publicKeyCopied)));
  }

  Future<void> _save(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final bytes = Uint8List.fromList(
      utf8.encode('${details.publicKeyOpenSsh}\n'),
    );
    try {
      final path = await FilePicker.saveFile(
        fileName: _fileName(details.algorithm),
        bytes: bytes,
      );
      if (path == null) return;
      messenger.showSnackBar(SnackBar(content: Text(l10n.publicKeySaved)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.publicKeySaveFailed)));
    }
  }

  String _fileName(SshKeyAlgorithm algorithm) => switch (algorithm) {
    SshKeyAlgorithm.ed25519 => 'id_ed25519.pub',
    SshKeyAlgorithm.rsa => 'id_rsa.pub',
    SshKeyAlgorithm.ecdsa => 'id_ecdsa.pub',
    SshKeyAlgorithm.securityKeyEd25519 => 'id_ed25519_sk.pub',
    SshKeyAlgorithm.securityKeyEcdsa => 'id_ecdsa_sk.pub',
    SshKeyAlgorithm.unknown => 'id_key.pub',
  };
}

class _PublicKeyBox extends StatelessWidget {
  const _PublicKeyBox({required this.publicKey});

  final String publicKey;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(ExpressiveRadii.large),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SelectableText(
          publicKey,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 12.5,
            height: 1.35,
            color: colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _PrivateKeyNote extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Material(
      color: colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(ExpressiveRadii.large),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.shield_outlined,
              size: 20,
              color: colorScheme.onSecondaryContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                context.l10n.publicKeyPrivateNote,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSecondaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
