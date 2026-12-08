import 'dart:io';

import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/core/presentation/open_url.dart';
import 'package:conduit/core/presentation/support_link.dart';
import 'package:conduit/core/presentation/system_navigation_insets.dart';
import 'package:conduit/core/theme/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The commit of a local dev build, passed as
/// `--dart-define=CONDUIT_COMMIT=<short sha>`. Empty in release builds.
const conduitBuildCommit = String.fromEnvironment('CONDUIT_COMMIT');

/// ` · dev abc1234` for a dev build, nothing for a release.
String get _devSuffix =>
    conduitBuildCommit.isEmpty ? '' : ' · dev $conduitBuildCommit';

/// `1.5.0 (43)`, from the version Flutter embeds at build time, plus the
/// commit on dev builds.
String get _versionLabel =>
    '${appBuildName ?? '?'} (${appBuildNumber ?? '?'})$_devSuffix';

/// "Version 1.5.0 (43)", with the commit on dev builds, so a glance tells
/// which build is installed.
String conduitVersionText(BuildContext context) =>
    context.l10n.aboutVersion(appBuildName ?? '?', appBuildNumber ?? '?') +
    _devSuffix;

const _repoUrl = 'https://github.com/gwitko/Conduit';
const _issuesUrl = 'https://github.com/gwitko/Conduit/issues/new';
const _channel = MethodChannel('conduit/app_info');

Future<void> showAboutConduitSheet({required BuildContext context}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemUiOverlayStyle(Theme.of(context).brightness),
      child: const _AboutSheet(),
    ),
  );
}

/// Version, platform and device, for pasting into a bug report.
Future<String> conduitDebugInfo() async {
  String? device;
  try {
    device = await _channel.invokeMethod<String>('deviceInfo');
  } on MissingPluginException {
    device = null;
  } on PlatformException {
    device = null;
  }
  final platform = switch (defaultTargetPlatform) {
    TargetPlatform.android => 'Android',
    TargetPlatform.iOS => 'iOS',
    _ => Platform.operatingSystem,
  };
  return [
    'Conduit $_versionLabel',
    device ?? '$platform ${Platform.operatingSystemVersion}',
    'Locale: ${Platform.localeName}',
  ].join('\n');
}

/// About Conduit as a page, opened from Settings.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.aboutTitle)),
      body: const _AboutSheet(asPage: true),
    );
  }
}

class _AboutSheet extends StatefulWidget {
  const _AboutSheet({this.asPage = false});

  /// Inside [AboutPage], whose app bar carries the title.
  final bool asPage;

  @override
  State<_AboutSheet> createState() => _AboutSheetState();
}

class _AboutSheetState extends State<_AboutSheet> {
  late final Future<bool> _supportLinks = SupportLink.available();

  void _snack(String message) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _open(String url) async {
    final opened = await openOrCopyUrl(url);
    if (!opened && mounted) _snack(context.l10n.aboutLinkCopied);
  }

  Future<void> _copyDebugInfo() async {
    final info = await conduitDebugInfo();
    await Clipboard.setData(ClipboardData(text: info));
    if (mounted) _snack(context.l10n.aboutDebugInfoCopied);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    return SafeArea(
      top: !widget.asPage,
      bottom: shouldApplyBottomSafeArea(context),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        child: FutureBuilder<bool>(
          future: _supportLinks,
          builder: (context, snapshot) {
            final items = <Widget>[
              ExpressiveTile(
                leading: const ShapeAvatar(
                  icon: Icons.code_rounded,
                  size: 40,
                  shape: ExpressiveShapeKind.cookie6,
                ),
                title: Text(l10n.aboutSource),
                subtitle: const Text('github.com/gwitko/Conduit'),
                trailing: Icon(
                  Icons.open_in_new_rounded,
                  color: scheme.onSurfaceVariant,
                ),
                onTap: () => _open(_repoUrl),
              ),
              ExpressiveTile(
                leading: const ShapeAvatar(
                  icon: Icons.bug_report_outlined,
                  size: 40,
                  shape: ExpressiveShapeKind.cookie4,
                  tone: ExpressiveTone.secondary,
                ),
                title: Text(l10n.aboutReportIssue),
                subtitle: Text(l10n.aboutReportIssueHint),
                trailing: Icon(
                  Icons.open_in_new_rounded,
                  color: scheme.onSurfaceVariant,
                ),
                onTap: () => _open(_issuesUrl),
              ),
              ExpressiveTile(
                leading: const ShapeAvatar(
                  icon: Icons.content_copy_rounded,
                  size: 40,
                  shape: ExpressiveShapeKind.clover4,
                  tone: ExpressiveTone.tertiary,
                ),
                title: Text(l10n.aboutCopyDebugInfo),
                subtitle: Text(l10n.aboutCopyDebugInfoHint),
                onTap: _copyDebugInfo,
              ),
              ExpressiveTile(
                leading: const ShapeAvatar(
                  icon: Icons.description_outlined,
                  size: 40,
                  tone: ExpressiveTone.neutral,
                ),
                title: Text(l10n.aboutLicenses),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Conduit',
                ),
              ),
              if (snapshot.data ?? false)
                ExpressiveTile(
                  leading: const ShapeAvatar(
                    icon: Icons.coffee_rounded,
                    size: 40,
                    shape: ExpressiveShapeKind.softBurst,
                    tone: ExpressiveTone.solid,
                  ),
                  title: Text(l10n.supportButton),
                  subtitle: const Text('ko-fi.com/gwitko'),
                  trailing: Icon(
                    Icons.open_in_new_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
                  onTap: SupportLink.open,
                ),
            ];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!widget.asPage) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      l10n.aboutTitle,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    conduitVersionText(context),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ExpressiveGroup(children: items),
              ],
            );
          },
        ),
      ),
    );
  }
}
