import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/features/terminal/domain/host_key_prompt.dart';
import 'package:flutter/material.dart';

Future<HostKeyDecision?> showHostKeyPromptDialog({
  required BuildContext context,
  required HostKeyPromptRequest request,
}) {
  final isMismatch = request.kind == HostKeyPromptKind.mismatch;
  return showDialog<HostKeyDecision>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      final colorScheme = Theme.of(context).colorScheme;
      return AlertDialog(
        icon: Icon(
          isMismatch ? Icons.warning_amber_rounded : Icons.shield_outlined,
          color: isMismatch ? colorScheme.error : colorScheme.primary,
        ),
        title: Text(
          isMismatch
              ? context.l10n.hostKeyChangedTitle
              : context.l10n.hostKeyTrustTitle,
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isMismatch)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    context.l10n.hostKeyMismatchBody(
                      request.host,
                      request.port,
                    ),
                    style: TextStyle(color: colorScheme.error),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    context.l10n.hostKeyUnknownBody(request.host, request.port),
                  ),
                ),
              _PromptFields(
                fields: [
                  (
                    label: context.l10n.labelHost,
                    value: '${request.host}:${request.port}',
                  ),
                  (label: context.l10n.labelAlgorithm, value: request.type),
                  (
                    label: context.l10n.labelFingerprint,
                    value: request.fingerprint,
                  ),
                ],
              ),
              if (isMismatch && request.existing != null) ...[
                const SizedBox(height: 20),
                Text(
                  context.l10n.hostKeyPreviouslyTrusted,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                _PromptFields(
                  fields: [
                    (
                      label: context.l10n.labelAlgorithm,
                      value: request.existing!.type,
                    ),
                    (
                      label: context.l10n.labelFingerprint,
                      value: request.existing!.fingerprint,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(HostKeyDecision.reject),
            child: Text(context.l10n.actionReject),
          ),
          FilledButton(
            style: isMismatch
                ? FilledButton.styleFrom(
                    backgroundColor: colorScheme.error,
                    foregroundColor: colorScheme.onError,
                  )
                : null,
            onPressed: () => Navigator.of(context).pop(HostKeyDecision.trust),
            child: Text(
              isMismatch
                  ? context.l10n.hostKeyTrustNew
                  : context.l10n.actionTrust,
            ),
          ),
        ],
      );
    },
  );
}

/// Key details as one M3 Expressive group: tonal blocks with large outer
/// and small inner corners instead of dividers.
class _PromptFields extends StatelessWidget {
  const _PromptFields({required this.fields});

  final List<({String label, String value})> fields;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, field) in fields.indexed) ...[
          if (index > 0) const SizedBox(height: 2),
          DecoratedBox(
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: expressiveGroupRadius(index, fields.length),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    field.label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  SelectableText(
                    field.value,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
