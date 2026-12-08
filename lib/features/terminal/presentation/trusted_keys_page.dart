import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/conduit_brand.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/core/presentation/system_navigation_insets.dart';
import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/features/terminal/domain/cert_authority.dart';
import 'package:conduit/features/terminal/domain/host_key_verifier.dart';
import 'package:flutter/material.dart';

class TrustedKeysPage extends StatefulWidget {
  const TrustedKeysPage({
    required this.verifier,
    this.themeController,
    super.key,
  });

  final HostKeyVerifier verifier;
  final ThemeController? themeController;

  @override
  State<TrustedKeysPage> createState() => _TrustedKeysPageState();
}

class _TrustedKeysPageState extends State<TrustedKeysPage> {
  Future<(List<CertAuthority>, List<HostKeyRecord>)>? _future;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    setState(() {
      _future = () async {
        final authorities = await widget.verifier.loadCertAuthorities();
        final records = await widget.verifier.loadTrustedKeys();
        return (authorities, records);
      }();
    });
  }

  Future<void> _confirmRemove(HostKeyRecord record) async {
    final removed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.trustedKeysForgetTitle),
        content: Text(
          context.l10n.trustedKeysForgetBody(record.host, record.port),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.actionCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.actionForget),
          ),
        ],
      ),
    );
    if (removed ?? false) {
      await widget.verifier.removeTrustedKey(record.host, record.port);
      if (mounted) _refresh();
    }
  }

  Future<void> _addAuthorities() async {
    final added = await showDialog<List<CertAuthority>>(
      context: context,
      builder: (context) => const _AddAuthorityDialog(),
    );
    if (added == null || added.isEmpty) return;
    await widget.verifier.saveCertAuthorities([
      ...await widget.verifier.loadCertAuthorities(),
      ...added,
    ]);
    if (mounted) _refresh();
  }

  Future<void> _confirmRemoveAuthority(CertAuthority authority) async {
    final removed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.certAuthoritiesRemoveTitle),
        content: Text(context.l10n.certAuthoritiesRemoveBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.actionCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.actionRemove),
          ),
        ],
      ),
    );
    if (!(removed ?? false)) return;
    final authorities = await widget.verifier.loadCertAuthorities();
    await widget.verifier.saveCertAuthorities(
      authorities.where((existing) => existing != authority).toList(),
    );
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.themeController?.palette;
    final body = SafeArea(
      bottom: shouldApplyBottomSafeArea(context),
      child: Column(
        children: [
          _Header(
            onBack: () => Navigator.of(context).pop(),
            onAddAuthority: _addAuthorities,
          ),
          Expanded(
            child: FutureBuilder<(List<CertAuthority>, List<HostKeyRecord>)>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final (authorities, records) =
                    snapshot.data ??
                    (const <CertAuthority>[], <HostKeyRecord>[]);
                if (authorities.isEmpty && records.isEmpty) {
                  return const _EmptyState();
                }
                records.sort((a, b) => a.host.compareTo(b.host));
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  children: [
                    if (authorities.isNotEmpty) ...[
                      _SectionLabel(
                        title: context.l10n.certAuthoritiesTitle,
                        subtitle: context.l10n.certAuthoritiesHint,
                      ),
                      for (var i = 0; i < authorities.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: _AuthorityTile(
                            authority: authorities[i],
                            borderRadius: expressiveGroupRadius(
                              i,
                              authorities.length,
                            ),
                            onRemove: () =>
                                _confirmRemoveAuthority(authorities[i]),
                          ),
                        ),
                      if (records.isNotEmpty)
                        _SectionLabel(title: context.l10n.trustedKeysHostKeys),
                    ],
                    for (var i = 0; i < records.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: _TrustedKeyTile(
                          record: records[i],
                          borderRadius: expressiveGroupRadius(
                            i,
                            records.length,
                          ),
                          onRemove: () => _confirmRemove(records[i]),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      body: palette == null
          ? body
          : ConduitBackdrop(palette: palette, child: body),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack, required this.onAddAuthority});

  final VoidCallback onBack;
  final VoidCallback onAddAuthority;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 20),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.trustedKeysTitle,
                  style: theme.textTheme.headlineSmall,
                ),
                Text(
                  context.l10n.trustedKeysSubtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: context.l10n.certAuthoritiesAdd,
            onPressed: onAddAuthority,
            icon: const Icon(Icons.add_moderator_outlined),
          ),
        ],
      ),
    );
  }
}

class _TrustedKeyTile extends StatelessWidget {
  const _TrustedKeyTile({
    required this.record,
    required this.borderRadius,
    required this.onRemove,
  });

  final HostKeyRecord record;
  final BorderRadius borderRadius;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Material(
      color: colorScheme.surfaceContainer,
      borderRadius: borderRadius,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ShapeAvatar(
              icon: Icons.verified_user_outlined,
              shape: ExpressiveShapeKind.cookie4,
              size: 44,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${record.host}:${record.port}',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    record.type,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(
                        ExpressiveRadii.medium,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: SelectableText(
                        record.fingerprint,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: context.l10n.actionForget,
              icon: const Icon(Icons.delete_outline_rounded),
              color: colorScheme.error,
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ShapeAvatar(
              icon: Icons.shield_outlined,
              shape: ExpressiveShapeKind.cookie4,
              size: 96,
            ),
            const SizedBox(height: 24),
            Text(
              context.l10n.trustedKeysEmptyTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.trustedKeysEmpty,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AuthorityTile extends StatelessWidget {
  const _AuthorityTile({
    required this.authority,
    required this.borderRadius,
    required this.onRemove,
  });

  final CertAuthority authority;
  final BorderRadius borderRadius;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final detail = [
      authority.keyType,
      if (authority.comment.isNotEmpty) authority.comment,
    ].join(' · ');
    return Material(
      color: colorScheme.surfaceContainer,
      borderRadius: borderRadius,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ShapeAvatar(
              icon: Icons.workspace_premium_outlined,
              shape: ExpressiveShapeKind.cookie4,
              size: 44,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(authority.patterns, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(
                        ExpressiveRadii.medium,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: SelectableText(
                        authority.fingerprint,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: context.l10n.actionRemove,
              icon: const Icon(Icons.delete_outline_rounded),
              color: colorScheme.error,
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}

class _AddAuthorityDialog extends StatefulWidget {
  const _AddAuthorityDialog();

  @override
  State<_AddAuthorityDialog> createState() => _AddAuthorityDialogState();
}

class _AddAuthorityDialogState extends State<_AddAuthorityDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    try {
      final authorities = CertAuthority.parseLines(_controller.text);
      if (authorities.isEmpty) return;
      Navigator.of(context).pop(authorities);
    } on FormatException catch (error) {
      setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.certAuthoritiesAdd),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.certAuthoritiesAddBody),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autofocus: true,
              minLines: 3,
              maxLines: 8,
              autocorrect: false,
              enableSuggestions: false,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
              decoration: InputDecoration(
                hintText:
                    '@cert-authority *.example.com ssh-ed25519 AAAA… My CA',
                errorText: _error,
                errorMaxLines: 3,
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.actionCancel),
        ),
        FilledButton(onPressed: _submit, child: Text(context.l10n.actionAdd)),
      ],
    );
  }
}
