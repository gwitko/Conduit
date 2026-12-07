import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/domain/ssh_key.dart';
import 'package:conduit/features/hosts/presentation/widgets/host_form_chrome.dart';
import 'package:flutter/material.dart';

class HardwareKeyList extends StatelessWidget {
  const HardwareKeyList({
    required this.entries,
    required this.inspections,
    required this.errorText,
    required this.onAdd,
    required this.onRename,
    required this.onRemove,
    required this.onViewPublicKey,
    super.key,
  });

  final List<HardwareKeyEntry> entries;
  final Map<String, SshKeyInspection> inspections;
  final String? errorText;
  final VoidCallback onAdd;
  final ValueChanged<HardwareKeyEntry> onRename;
  final ValueChanged<HardwareKeyEntry> onRemove;
  final ValueChanged<HardwareKeyEntry> onViewPublicKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            entries.isEmpty
                ? context.l10n.hardwareKeysTitle
                : context.l10n.hardwareKeysCount(entries.length),
            style: theme.textTheme.titleSmall,
          ),
        ),
        const SizedBox(height: 10),
        if (entries.isEmpty)
          _EmptyState()
        else
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) const SizedBox(height: 2),
            _HardwareKeyCard(
              entry: entries[i],
              index: i,
              count: entries.length,
              inspection: inspections[entries[i].id],
              onRename: () => onRename(entries[i]),
              onRemove: () => onRemove(entries[i]),
              onViewPublicKey: () => onViewPublicKey(entries[i]),
            ),
          ],
        if (errorText != null) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              errorText!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.error,
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          onPressed: onAdd,
          icon: const Icon(Icons.add_rounded),
          label: Text(context.l10n.addHardwareKeyTitle),
        ),
      ],
    );
  }
}

String displayLabelForHardwareKey(
  AppLocalizations l10n,
  HardwareKeyEntry entry,
  int index,
  SshKeyInspection? inspection,
) {
  if (entry.label.trim().isNotEmpty) {
    return entry.label.trim();
  }
  final comment = inspection?.details?.comment.trim() ?? '';
  if (comment.isNotEmpty) {
    return comment;
  }
  return l10n.hardwareKeyItemTitle(index + 1);
}

class _HardwareKeyCard extends StatelessWidget {
  const _HardwareKeyCard({
    required this.entry,
    required this.index,
    required this.count,
    required this.inspection,
    required this.onRename,
    required this.onRemove,
    required this.onViewPublicKey,
  });

  final HardwareKeyEntry entry;
  final int index;
  final int count;
  final SshKeyInspection? inspection;
  final VoidCallback onRename;
  final VoidCallback onRemove;
  final VoidCallback onViewPublicKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final details = inspection?.details;
    return Material(
      color: colorScheme.surfaceContainerHighest,
      borderRadius: expressiveGroupRadius(index, count),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 4, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const ShapeAvatar(
                  icon: Icons.usb_rounded,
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
                        displayLabelForHardwareKey(
                          context.l10n,
                          entry,
                          index,
                          inspection,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                      if (details != null)
                        Text(
                          details.algorithm.label,
                          maxLines: 1,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                PopupMenuButton<_HardwareKeyAction>(
                  tooltip: context.l10n.hardwareKeysOptions,
                  icon: Icon(
                    Icons.more_vert_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  onSelected: (action) => switch (action) {
                    _HardwareKeyAction.rename => onRename(),
                    _HardwareKeyAction.remove => onRemove(),
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: _HardwareKeyAction.rename,
                      child: Text(context.l10n.actionRename),
                    ),
                    PopupMenuItem(
                      value: _HardwareKeyAction.remove,
                      child: Text(context.l10n.actionRemove),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Text(
                details?.fingerprintSha256 ?? context.l10n.keyChecking,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: details == null ? null : onViewPublicKey,
              icon: const Icon(Icons.key_rounded, size: 18),
              label: Text(context.l10n.hostCardViewPublicKey),
            ),
          ],
        ),
      ),
    );
  }
}

enum _HardwareKeyAction { rename, remove }

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return HostFormNotice(
      icon: Icons.usb_off_rounded,
      tone: ExpressiveTone.neutral,
      message: context.l10n.hardwareKeysEmpty,
    );
  }
}
