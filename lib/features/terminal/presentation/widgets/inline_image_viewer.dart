import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/features/terminal/domain/terminal_inline_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

/// Shows the image in [current] full screen, with pinch-zoom and save. While
/// it is open, assigning a new image to [current] swaps it in place, so a
/// script printing one plot after another doesn't stack viewers.
Future<void> showInlineImageViewer(
  BuildContext context,
  ValueNotifier<TerminalInlineImage> current,
) {
  return showDialog<void>(
    context: context,
    useSafeArea: false,
    builder: (context) => Dialog.fullscreen(
      child: ValueListenableBuilder<TerminalInlineImage>(
        valueListenable: current,
        builder: (context, image, _) => _InlineImageView(image: image),
      ),
    ),
  );
}

class _InlineImageView extends StatelessWidget {
  const _InlineImageView({required this.image});

  final TerminalInlineImage image;

  String get _fileName => image.name ?? 'image.png';

  Future<void> _save(BuildContext context) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final l10n = context.l10n;
    try {
      final path = await FilePicker.saveFile(
        fileName: _fileName,
        bytes: image.bytes,
      );
      if (path == null) return;
      messenger?.showSnackBar(SnackBar(content: Text(l10n.inlineImageSaved)));
    } catch (_) {
      messenger?.showSnackBar(
        SnackBar(content: Text(l10n.inlineImageSaveFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.actionClose,
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          image.name ?? l10n.inlineImageTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: l10n.actionSave,
            icon: const Icon(Icons.download_rounded),
            onPressed: () => _save(context),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: InteractiveViewer(
          // A new image starts unzoomed.
          key: ObjectKey(image),
          maxScale: 8,
          child: Center(
            child: Image.memory(
              image.bytes,
              gaplessPlayback: true,
              errorBuilder: (context, error, stackTrace) => Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.inlineImageUnsupported,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
