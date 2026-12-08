import 'package:conduit/core/l10n/l10n.dart';
import 'package:flutter/material.dart';

class HostSearchField extends StatelessWidget {
  const HostSearchField({
    required this.controller,
    required this.onChanged,
    required this.hasContent,
    required this.onClear,
    this.trailing = const [],
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool hasContent;
  final VoidCallback onClear;

  /// Actions at the end of the pill, after the clear button: the home
  /// screen puts Lock and Settings here, so the search bar is its top bar.
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: context.l10n.hostsSearchHint,
        // M3 search bar: a full pill on the highest container.
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(999)),
          borderSide: BorderSide.none,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(999)),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(999)),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.primary,
            width: 2,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        prefixIcon: const Padding(
          padding: EdgeInsetsDirectional.only(start: 12, end: 4),
          child: Icon(Icons.search_rounded, size: 24),
        ),
        suffixIcon: hasContent || trailing.isNotEmpty
            ? Padding(
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasContent)
                      IconButton(
                        tooltip: context.l10n.actionClear,
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          controller.clear();
                          onClear();
                        },
                      ),
                    ...trailing,
                  ],
                ),
              )
            : null,
      ),
    );
  }
}
