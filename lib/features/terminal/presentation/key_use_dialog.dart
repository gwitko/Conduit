import 'dart:async';

import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/features/terminal/domain/key_use_approval.dart';
import 'package:flutter/material.dart';

/// Asks whether a program on another machine may use a key.
///
/// Face ID alone isn't enough here: it scans the moment it is asked and never
/// shows the reason, so a glance at the phone would approve a request the
/// user hasn't read. Resolves to false when nobody answers within [timeout],
/// by which time the program asking has usually given up.
Future<bool> showKeyUseDialog(
  BuildContext context,
  KeyUseRequest request, {
  Duration timeout = const Duration(minutes: 1),
}) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _KeyUseDialog(request: request, timeout: timeout),
    ) ??
    false;

class _KeyUseDialog extends StatefulWidget {
  const _KeyUseDialog({required this.request, required this.timeout});

  final KeyUseRequest request;
  final Duration timeout;

  @override
  State<_KeyUseDialog> createState() => _KeyUseDialogState();
}

class _KeyUseDialogState extends State<_KeyUseDialog> {
  late final Timer _expiry;

  @override
  void initState() {
    super.initState();
    _expiry = Timer(widget.timeout, () {
      final route = ModalRoute.of(context);
      if (route != null && route.isActive) {
        Navigator.of(context).removeRoute(route, false);
      }
    });
  }

  @override
  void dispose() {
    _expiry.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final KeyUseRequest(:keyName, :machine, :loginUser) = widget.request;
    return AlertDialog(
      icon: const Icon(Icons.vpn_key_outlined),
      title: Text(l10n.keyUseTitle(keyName)),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              loginUser == null
                  ? l10n.keyUseSignBody(machine)
                  : l10n.keyUseLoginBody(machine, loginUser),
            ),
            const SizedBox(height: 12),
            Text(l10n.keyUseWarning),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.keyUseDeny),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.keyUseApprove),
        ),
      ],
    );
  }
}
