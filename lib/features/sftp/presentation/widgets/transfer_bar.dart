import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/features/sftp/presentation/sftp_browser_controller.dart';
import 'package:flutter/material.dart';

class TransferBar extends StatelessWidget {
  const TransferBar({required this.transfer, super.key});

  final SftpTransfer transfer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Material(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(ExpressiveRadii.groupOuter),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ShapeAvatar(
                    icon: transfer.isUpload
                        ? Icons.upload_rounded
                        : Icons.download_rounded,
                    size: 36,
                    shape: ExpressiveShapeKind.cookie4,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.l10n.sftpTransferProgress(
                        transfer.isUpload
                            ? context.l10n.sftpUploading
                            : context.l10n.sftpDownloading,
                        transfer.name,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(value: transfer.fraction),
            ],
          ),
        ),
      ),
    );
  }
}
