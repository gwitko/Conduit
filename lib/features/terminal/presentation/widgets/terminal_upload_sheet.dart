import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/features/terminal/presentation/terminal_upload_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Formats a byte count for display: `532 B`, `1.4 MB`, `2.1 GB`.
String formatUploadSize(int bytes) {
  if (bytes < 1024) {
    return '$bytes B';
  }
  const units = ['KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unit = -1;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit += 1;
  }
  return '${value.toStringAsFixed(value >= 100 ? 0 : 1)} ${units[unit]}';
}

/// Shows the confirm → progress → result flow for one upload batch.
///
/// The sheet drives [controller]; nothing uploads until the user confirms.
/// On success the user can insert the shell-quoted remote paths into the
/// terminal ([onInsert]) or copy them to the clipboard.
Future<void> showTerminalUploadSheet({
  required BuildContext context,
  required TerminalUploadController controller,
  required ValueChanged<String> onInsert,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    builder: (context) =>
        TerminalUploadSheet(controller: controller, onInsert: onInsert),
  );
}

class TerminalUploadSheet extends StatelessWidget {
  const TerminalUploadSheet({
    required this.controller,
    required this.onInsert,
    super.key,
  });

  final TerminalUploadController controller;
  final ValueChanged<String> onInsert;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final items = controller.items;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(_title(context), style: theme.textTheme.titleLarge),
              ),
              const SizedBox(height: 4),
              if (controller.destination != null) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    controller.destination!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontFamily: 'monospace',
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final (index, item) in items.indexed) ...[
                      if (index > 0) const SizedBox(height: 2),
                      _UploadItemTile(
                        item: item,
                        phase: controller.phase,
                        borderRadius: expressiveGroupRadius(
                          index,
                          items.length,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (controller.phase == TerminalUploadPhase.failed) ...[
                const SizedBox(height: 12),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(ExpressiveRadii.large),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Text(
                      context.l10n.uploadFailedBody,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              _buildActions(context),
            ],
          ),
        );
      },
    );
  }

  String _title(BuildContext context) {
    return switch (controller.phase) {
      TerminalUploadPhase.confirming => context.l10n.uploadTitleConfirming,
      TerminalUploadPhase.connecting => context.l10n.uploadTitleConnecting,
      TerminalUploadPhase.uploading => context.l10n.uploadTitleUploading,
      TerminalUploadPhase.success => context.l10n.uploadTitleSuccess,
      TerminalUploadPhase.failed => context.l10n.uploadTitleFailed,
      TerminalUploadPhase.cancelled => context.l10n.uploadTitleCancelled,
    };
  }

  Widget _buildActions(BuildContext context) {
    switch (controller.phase) {
      case TerminalUploadPhase.confirming:
        return Row(
          children: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(context.l10n.actionCancel),
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: controller.uploadAll,
              icon: const Icon(Icons.upload_rounded),
              label: Text(context.l10n.actionUpload),
            ),
          ],
        );
      case TerminalUploadPhase.connecting:
      case TerminalUploadPhase.uploading:
        return Row(
          children: [
            const Spacer(),
            FilledButton.tonal(
              onPressed: controller.cancel,
              child: Text(context.l10n.actionCancel),
            ),
          ],
        );
      case TerminalUploadPhase.success:
      case TerminalUploadPhase.cancelled:
      case TerminalUploadPhase.failed:
        final paths = controller.quotedPathsForInsertion;
        return Row(
          children: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(context.l10n.actionClose),
            ),
            const Spacer(),
            if (paths.isNotEmpty) ...[
              IconButton.filledTonal(
                tooltip: context.l10n.uploadCopyPaths,
                icon: const Icon(Icons.copy_rounded),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: paths));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.l10n.uploadPathsCopied)),
                  );
                },
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () {
                  onInsert(paths);
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.keyboard_return_rounded),
                label: Text(context.l10n.uploadInsertPath),
              ),
            ],
          ],
        );
    }
  }
}

class _UploadItemTile extends StatelessWidget {
  const _UploadItemTile({
    required this.item,
    required this.phase,
    required this.borderRadius,
  });

  final TerminalUploadItem item;
  final TerminalUploadPhase phase;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final subtitle = item.done
        ? item.remotePath ?? formatUploadSize(item.file.size)
        : context.l10n.uploadProgress(
            formatUploadSize(item.bytesSent),
            formatUploadSize(item.file.size),
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: borderRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
        child: Row(
          children: [
            ShapeAvatar(
              icon: item.done
                  ? Icons.check_rounded
                  : Icons.insert_drive_file_outlined,
              shape: item.done
                  ? ExpressiveShapeKind.softBurst
                  : ExpressiveShapeKind.cookie9,
              tone: item.done
                  ? ExpressiveTone.tertiary
                  : ExpressiveTone.neutral,
              size: 40,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.file.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatUploadSize(item.file.size),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  if (phase == TerminalUploadPhase.uploading && !item.done) ...[
                    const SizedBox(height: 6),
                    LinearProgressIndicator(value: item.fraction),
                  ],
                  if (item.done || phase != TerminalUploadPhase.confirming)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                          color: scheme.onSurfaceVariant,
                        ),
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
