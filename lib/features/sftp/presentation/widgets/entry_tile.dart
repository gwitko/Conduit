import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/features/sftp/domain/sftp_entry.dart';
import 'package:flutter/material.dart';

enum EntryAction { download, rename, delete, copyPath }

class EntryTile extends StatelessWidget {
  const EntryTile({
    required this.entry,
    required this.onTap,
    required this.onAction,
    this.radius,
    super.key,
  });

  final SftpEntry entry;
  final VoidCallback onTap;
  final ValueChanged<EntryAction> onAction;

  /// Corners for this tile's place in the list; a lone tile by default.
  final BorderRadius? radius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Material(
      color: colorScheme.surfaceContainer,
      borderRadius: radius ?? BorderRadius.circular(ExpressiveRadii.groupOuter),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
          child: Row(
            children: [
              _EntryIcon(entry: entry),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _subtitle(entry),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              _EntryActionsButton(entry: entry, onAction: onAction),
            ],
          ),
        ),
      ),
    );
  }

  String _subtitle(SftpEntry entry) {
    final parts = <String>[];
    if (entry.isDirectory) {
      parts.add('folder');
    } else if (entry.isSymlink) {
      parts.add('link');
    } else if (entry.size != null) {
      parts.add(_formatSize(entry.size!));
    }
    final modified = entry.modifiedAt;
    if (modified != null) {
      parts.add(_formatDate(modified));
    }
    final perms = entry.permissionString;
    if (perms.isNotEmpty) {
      parts.add(perms);
    }
    return parts.join('  ·  ');
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    const units = ['KB', 'MB', 'GB', 'TB'];
    var size = bytes / 1024;
    var unit = 0;
    while (size >= 1024 && unit < units.length - 1) {
      size /= 1024;
      unit++;
    }
    return '${size.toStringAsFixed(size >= 10 ? 0 : 1)} ${units[unit]}';
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
  }
}

class _EntryActionsButton extends StatelessWidget {
  const _EntryActionsButton({required this.entry, required this.onAction});

  final SftpEntry entry;
  final ValueChanged<EntryAction> onAction;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 44,
      height: 48,
      child: PopupMenuButton<EntryAction>(
        tooltip: context.l10n.sftpItemOptions,
        padding: EdgeInsets.zero,
        iconSize: 22,
        icon: Icon(
          Icons.more_vert_rounded,
          color: colorScheme.onSurfaceVariant,
        ),
        onSelected: onAction,
        itemBuilder: (context) => [
          PopupMenuItem(
            value: EntryAction.download,
            child: ListTile(
              leading: const Icon(Icons.download_rounded),
              title: Text(
                entry.isDirectory
                    ? context.l10n.actionDownloadAsTar
                    : context.l10n.actionDownload,
              ),
              contentPadding: EdgeInsets.zero,
              minLeadingWidth: 24,
            ),
          ),
          PopupMenuItem(
            value: EntryAction.copyPath,
            child: ListTile(
              leading: const Icon(Icons.copy_rounded),
              title: Text(context.l10n.actionCopyPath),
              contentPadding: EdgeInsets.zero,
              minLeadingWidth: 24,
            ),
          ),
          PopupMenuItem(
            value: EntryAction.rename,
            child: ListTile(
              leading: const Icon(Icons.drive_file_rename_outline_rounded),
              title: Text(context.l10n.actionRename),
              contentPadding: EdgeInsets.zero,
              minLeadingWidth: 24,
            ),
          ),
          PopupMenuItem(
            value: EntryAction.delete,
            child: ListTile(
              leading: Icon(
                Icons.delete_outline_rounded,
                color: colorScheme.error,
              ),
              title: Text(context.l10n.actionDelete),
              contentPadding: EdgeInsets.zero,
              minLeadingWidth: 24,
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryIcon extends StatelessWidget {
  const _EntryIcon({required this.entry});

  final SftpEntry entry;

  @override
  Widget build(BuildContext context) {
    final (icon, shape, tone) = switch (entry.kind) {
      SftpEntryKind.directory => (
        Icons.folder_rounded,
        ExpressiveShapeKind.cookie6,
        ExpressiveTone.primary,
      ),
      SftpEntryKind.symlink => (
        Icons.link_rounded,
        ExpressiveShapeKind.clover4,
        ExpressiveTone.secondary,
      ),
      _ => (
        Icons.insert_drive_file_outlined,
        ExpressiveShapeKind.circle,
        ExpressiveTone.neutral,
      ),
    };
    return ShapeAvatar(icon: icon, shape: shape, tone: tone, size: 42);
  }
}
