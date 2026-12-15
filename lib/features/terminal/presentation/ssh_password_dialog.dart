import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/features/terminal/domain/ssh_password_interaction.dart';
import 'package:flutter/material.dart';

Future<String?> showSshPasswordDialog(
  BuildContext context,
  SshPasswordPromptRequest request,
) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _SshPasswordDialog(request: request),
  );
}

class _SshPasswordDialog extends StatefulWidget {
  const _SshPasswordDialog({required this.request});

  final SshPasswordPromptRequest request;

  @override
  State<_SshPasswordDialog> createState() => _SshPasswordDialogState();
}

class _SshPasswordDialogState extends State<_SshPasswordDialog> {
  final _controller = TextEditingController();
  bool _show = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    final label = request.prompt.trim().replaceFirst(RegExp(r':$'), '');
    final obscure = !request.echo && !_show;
    return AlertDialog(
      icon: const Icon(Icons.password_rounded),
      title: Text('${request.username}@${request.host}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (request.instruction.trim().isNotEmpty) ...[
            Text(
              request.instruction.trim(),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
          ],
          TextField(
            controller: _controller,
            autofocus: true,
            obscureText: obscure,
            enableSuggestions: false,
            autocorrect: false,
            keyboardType: TextInputType.visiblePassword,
            decoration: InputDecoration(
              labelText: label.isEmpty ? context.l10n.labelPassword : label,
              helperText: request.afterKey
                  ? context.l10n.sshPasswordAfterKeyHelper
                  : null,
              helperMaxLines: 2,
              suffixIcon: request.echo
                  ? null
                  : IconButton(
                      tooltip: _show
                          ? context.l10n.actionHide
                          : context.l10n.actionShow,
                      icon: Icon(
                        _show
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () => setState(() => _show = !_show),
                    ),
            ),
            onSubmitted: (value) => Navigator.of(context).pop(value),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.actionCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(context.l10n.actionContinue),
        ),
      ],
    );
  }
}
