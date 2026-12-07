import 'package:conduit/core/l10n/l10n.dart';
import 'package:flutter/material.dart';

class TagEditor extends StatelessWidget {
  const TagEditor({
    required this.tags,
    required this.controller,
    required this.focusNode,
    required this.onAdd,
    required this.onRemove,
    super.key,
  });

  final List<String> tags;
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onAdd;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          focusNode: focusNode,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: context.l10n.labelTags,
            hintText: context.l10n.hostFormTagsHint,
            prefixIcon: const Icon(Icons.tag_rounded),
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) {
                if (value.text.trim().isEmpty) return const SizedBox.shrink();
                return IconButton(
                  tooltip: context.l10n.hostFormAddTag,
                  icon: Icon(
                    Icons.add_circle_rounded,
                    color: colorScheme.primary,
                  ),
                  onPressed: () => onAdd(value.text),
                );
              },
            ),
          ),
          onSubmitted: (value) {
            onAdd(value);
            focusNode.requestFocus();
          },
          onChanged: (value) {
            if (value.contains(',')) {
              final parts = value.split(',');
              for (final part in parts.take(parts.length - 1)) {
                onAdd(part);
              }
              controller.text = parts.last.trimLeft();
              controller.selection = TextSelection.collapsed(
                offset: controller.text.length,
              );
            }
          },
        ),
        if (tags.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tag in tags)
                _EditableTagChip(label: tag, onRemove: () => onRemove(tag)),
            ],
          ),
        ],
      ],
    );
  }
}

class _EditableTagChip extends StatelessWidget {
  const _EditableTagChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InputChip(
      avatar: Icon(Icons.tag_rounded, color: colorScheme.onSecondaryContainer),
      label: Text(label),
      labelStyle: Theme.of(
        context,
      ).textTheme.labelLarge?.copyWith(color: colorScheme.onSecondaryContainer),
      backgroundColor: colorScheme.secondaryContainer,
      deleteIconColor: colorScheme.onSecondaryContainer,
      onDeleted: onRemove,
    );
  }
}
