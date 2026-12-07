import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/features/snippets/domain/terminal_snippet.dart';
import 'package:flutter/material.dart';

class SnippetListEditor extends StatelessWidget {
  const SnippetListEditor({
    required this.snippets,
    required this.onChanged,
    this.connectSnippetId = '',
    this.onConnectSnippetChanged,
    this.title,
    this.caption,
    super.key,
  });

  final List<TerminalSnippet> snippets;
  final ValueChanged<List<TerminalSnippet>> onChanged;
  final String connectSnippetId;
  final ValueChanged<String>? onConnectSnippetChanged;

  /// Heading shown above the list. Defaults to a localized "Snippets".
  final String? title;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Material(
      color: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title ?? context.l10n.labelSnippets,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              TextButton.icon(
                onPressed: () => _add(context),
                icon: const Icon(Icons.add_rounded),
                label: Text(context.l10n.actionAdd),
              ),
            ],
          ),
          if (caption != null) ...[
            const SizedBox(height: 4),
            Text(
              caption!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (snippets.isEmpty)
            Material(
              color: colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(ExpressiveRadii.groupOuter),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  context.l10n.snippetEmpty,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            for (var i = 0; i < snippets.length; i++) ...[
              if (i > 0) const SizedBox(height: 2),
              _SnippetTile(
                snippet: snippets[i],
                radius: expressiveGroupRadius(i, snippets.length),
                runOnConnect: snippets[i].id == connectSnippetId,
                canRunOnConnect: onConnectSnippetChanged != null,
                onToggleRunOnConnect: () => _toggleRunOnConnect(snippets[i]),
                onEdit: () => _edit(context, snippets[i]),
                onRemove: () => _remove(snippets[i]),
              ),
            ],
        ],
      ),
    );
  }

  Future<void> _add(BuildContext context) async {
    final snippet = await showSnippetDialog(context: context);
    if (snippet == null) {
      return;
    }
    onChanged([snippet, ...snippets]);
  }

  Future<void> _edit(BuildContext context, TerminalSnippet snippet) async {
    final next = await showSnippetDialog(context: context, initial: snippet);
    if (next == null) {
      return;
    }
    onChanged([
      for (final existing in snippets)
        existing.id == snippet.id ? next : existing,
    ]);
  }

  void _remove(TerminalSnippet snippet) {
    onChanged(snippets.where((item) => item.id != snippet.id).toList());
    if (connectSnippetId == snippet.id) {
      onConnectSnippetChanged?.call('');
    }
  }

  void _toggleRunOnConnect(TerminalSnippet snippet) {
    final callback = onConnectSnippetChanged;
    if (callback == null) {
      return;
    }
    callback(connectSnippetId == snippet.id ? '' : snippet.id);
  }
}

class _SnippetTile extends StatelessWidget {
  const _SnippetTile({
    required this.snippet,
    required this.radius,
    required this.runOnConnect,
    required this.canRunOnConnect,
    required this.onToggleRunOnConnect,
    required this.onEdit,
    required this.onRemove,
  });

  final TerminalSnippet snippet;
  final BorderRadius radius;
  final bool runOnConnect;
  final bool canRunOnConnect;
  final VoidCallback onToggleRunOnConnect;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final visiblePreview = snippet.hidden
        ? context.l10n.snippetHidden
        : snippet.submit
        ? context.l10n.snippetWithEnter(snippet.text)
        : snippet.text;
    return Material(
      color: colorScheme.surfaceContainer,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
        leading: ShapeAvatar(
          icon: snippet.hidden
              ? Icons.visibility_off_rounded
              : Icons.code_rounded,
          size: 40,
          shape: ExpressiveShapeKind.cookie4,
          tone: runOnConnect ? ExpressiveTone.solid : ExpressiveTone.secondary,
        ),
        title: Text(
          snippet.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          visiblePreview,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            fontFamily: 'monospace',
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (canRunOnConnect)
              IconButton(
                tooltip: runOnConnect
                    ? context.l10n.appearanceDisableRunOnConnect
                    : context.l10n.appearanceRunOnConnect,
                onPressed: onToggleRunOnConnect,
                isSelected: runOnConnect,
                icon: const Icon(Icons.play_circle_outline_rounded),
                selectedIcon: Icon(
                  Icons.play_circle_rounded,
                  color: colorScheme.primary,
                ),
              ),
            IconButton(
              tooltip: context.l10n.actionEdit,
              onPressed: onEdit,
              icon: const Icon(Icons.edit_rounded),
            ),
            IconButton(
              tooltip: context.l10n.actionRemove,
              onPressed: onRemove,
              icon: const Icon(Icons.remove_circle_outline_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

Future<TerminalSnippet?> showSnippetDialog({
  required BuildContext context,
  TerminalSnippet? initial,
}) {
  return showDialog<TerminalSnippet>(
    context: context,
    builder: (context) => _SnippetDialog(initial: initial),
  );
}

class _SnippetDialog extends StatefulWidget {
  const _SnippetDialog({this.initial});

  final TerminalSnippet? initial;

  @override
  State<_SnippetDialog> createState() => _SnippetDialogState();
}

class _SnippetDialogState extends State<_SnippetDialog> {
  late final TextEditingController _labelController;
  late final TextEditingController _textController;
  late bool _hidden;
  late bool _submit;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _labelController = TextEditingController(text: initial?.label ?? '');
    _textController = TextEditingController(text: initial?.text ?? '');
    _hidden = initial?.hidden ?? false;
    _submit = initial?.submit ?? true;
  }

  @override
  void dispose() {
    _labelController.dispose();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.initial == null
            ? context.l10n.snippetAdd
            : context.l10n.snippetEdit,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _labelController,
            autofocus: true,
            scrollPadding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
            decoration: InputDecoration(labelText: context.l10n.labelName),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _textController,
            scrollPadding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
            decoration: InputDecoration(
              labelText: context.l10n.snippetCommandLabel,
            ),
            style: const TextStyle(fontFamily: 'monospace'),
            obscureText: _hidden,
            minLines: _hidden ? 1 : 3,
            maxLines: _hidden ? 1 : 6,
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _submit,
            onChanged: (value) => setState(() => _submit = value ?? true),
            title: Text(context.l10n.snippetSendEnter),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _hidden,
            onChanged: (value) => setState(() => _hidden = value),
            title: Text(context.l10n.snippetHidden),
            subtitle: Text(context.l10n.snippetHiddenHint),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.actionCancel),
        ),
        FilledButton(
          onPressed: _submitSnippet,
          child: Text(
            widget.initial == null
                ? context.l10n.actionAdd
                : context.l10n.actionSave,
          ),
        ),
      ],
    );
  }

  void _submitSnippet() {
    final label = _labelController.text.trim();
    if (label.isEmpty) {
      return;
    }
    Navigator.of(context).pop(
      TerminalSnippet(
        id: widget.initial?.id ?? _newSnippetId(),
        label: label,
        text: _textController.text,
        hidden: _hidden,
        submit: _submit,
      ),
    );
  }
}

String _newSnippetId() {
  return 'snippet:${DateTime.now().microsecondsSinceEpoch}';
}
