import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/features/hosts/domain/ssh_key.dart';
import 'package:conduit/features/hosts/presentation/widgets/host_form_chrome.dart';
import 'package:flutter/material.dart';

class SshKeySummary extends StatelessWidget {
  const SshKeySummary({
    required this.inspection,
    required this.onViewPublicKey,
    super.key,
  });

  final SshKeyInspection inspection;
  final VoidCallback onViewPublicKey;

  @override
  Widget build(BuildContext context) {
    final details = inspection.details;
    return switch (inspection.status) {
      SshKeyStatus.valid when details != null => _KeyCard(
        details: details,
        onViewPublicKey: onViewPublicKey,
      ),
      SshKeyStatus.securityKeyStub when details != null => _KeyCard(
        details: details,
        onViewPublicKey: onViewPublicKey,
      ),
      SshKeyStatus.needsPassphrase => _KeyNotice(
        icon: Icons.lock_outline_rounded,
        message: context.l10n.sshKeyEncryptedHint,
        tone: _NoticeTone.info,
      ),
      SshKeyStatus.verifying => const _KeyChecking(),
      SshKeyStatus.wrongPassphrase => _KeyNotice(
        icon: Icons.lock_reset_rounded,
        message: context.l10n.hostKeyPassphraseMismatch,
        tone: _NoticeTone.error,
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

class _KeyCard extends StatelessWidget {
  const _KeyCard({required this.details, required this.onViewPublicKey});

  final SshKeyDetails details;
  final VoidCallback onViewPublicKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Material(
      color: colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(ExpressiveRadii.large),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ShapeAvatar(
                  icon: details.isSecurityKey
                      ? Icons.usb_rounded
                      : Icons.verified_user_rounded,
                  size: 40,
                  shape: ExpressiveShapeKind.clover4,
                  tone: ExpressiveTone.tertiary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        details.algorithm.label,
                        style: theme.textTheme.titleMedium,
                      ),
                      if (details.comment.isNotEmpty)
                        Text(
                          details.comment,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              details.fingerprintSha256,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onViewPublicKey,
                icon: const Icon(Icons.key_rounded, size: 18),
                label: Text(context.l10n.hostCardViewPublicKey),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KeyChecking extends StatelessWidget {
  const _KeyChecking();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return HostFormNotice(
      icon: Icons.hourglass_empty_rounded,
      message: context.l10n.keyCheckingPassphrase,
      leading: SizedBox.square(
        dimension: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: colorScheme.onSecondaryContainer,
        ),
      ),
    );
  }
}

enum _NoticeTone { info, error }

class _KeyNotice extends StatelessWidget {
  const _KeyNotice({
    required this.icon,
    required this.message,
    required this.tone,
  });

  final IconData icon;
  final String message;
  final _NoticeTone tone;

  @override
  Widget build(BuildContext context) {
    return HostFormNotice(
      icon: icon,
      message: message,
      tone: tone == _NoticeTone.error
          ? ExpressiveTone.error
          : ExpressiveTone.secondary,
    );
  }
}
