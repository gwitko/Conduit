import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/l10n/locale_controller.dart';
import 'package:conduit/core/presentation/about_sheet.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/core/presentation/language_sheet.dart';
import 'package:conduit/core/presentation/system_navigation_insets.dart';
import 'package:conduit/core/presentation/theme_sheet.dart';
import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/features/backup/data/app_backup_service.dart';
import 'package:conduit/features/backup/presentation/backup_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Everything that used to sit behind the row of buttons on the home
/// screen, as one page of settings with a page per topic.
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    required this.themeController,
    required this.localeController,
    required this.onTrustedKeys,
    this.backupService,
    this.onKeys,
    super.key,
  });

  final ThemeController themeController;
  final LocaleController localeController;
  final AppBackupService? backupService;
  final VoidCallback onTrustedKeys;

  /// Opens the keychain (#158); null hides the row.
  final VoidCallback? onKeys;

  void _push(BuildContext context, WidgetBuilder builder) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: builder));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final backup = backupService;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: SafeArea(
        top: false,
        bottom: shouldApplyBottomSafeArea(context),
        child: ListenableBuilder(
          listenable: localeController,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              ExpressiveSectionHeader(title: l10n.settingsSectionGeneral),
              ExpressiveGroup(
                children: [
                  _SettingsRow(
                    icon: Icons.translate_rounded,
                    shape: ExpressiveShapeKind.cookie6,
                    tone: ExpressiveTone.primary,
                    title: l10n.languageTitle,
                    subtitle: _languageName(context),
                    onTap: () => _push(
                      context,
                      (_) => LanguagePage(controller: localeController),
                    ),
                  ),
                  _SettingsRow(
                    icon: Icons.palette_outlined,
                    shape: ExpressiveShapeKind.cookie9,
                    tone: ExpressiveTone.secondary,
                    title: l10n.appearanceTitle,
                    subtitle: l10n.settingsAppearanceHint,
                    onTap: () => _push(
                      context,
                      (_) => AppearancePage(controller: themeController),
                    ),
                  ),
                  _SettingsRow(
                    icon: Icons.terminal_rounded,
                    shape: ExpressiveShapeKind.clover4,
                    tone: ExpressiveTone.tertiary,
                    title: l10n.appearanceSectionTerminal,
                    subtitle: l10n.settingsTerminalHint,
                    onTap: () => _push(
                      context,
                      (_) => TerminalSettingsPage(controller: themeController),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              ExpressiveSectionHeader(title: l10n.settingsSectionSecurity),
              ExpressiveGroup(
                children: [
                  if (onKeys != null)
                    _SettingsRow(
                      icon: Icons.key_rounded,
                      shape: ExpressiveShapeKind.softBurst,
                      tone: ExpressiveTone.primary,
                      title: l10n.keysTitle,
                      subtitle: l10n.settingsKeysHint,
                      onTap: onKeys!,
                    ),
                  _SettingsRow(
                    icon: Icons.shield_outlined,
                    shape: ExpressiveShapeKind.cookie4,
                    tone: ExpressiveTone.secondary,
                    title: l10n.trustedKeysTitle,
                    subtitle: l10n.settingsTrustedKeysHint,
                    onTap: onTrustedKeys,
                  ),
                ],
              ),
              if (backup != null) ...[
                const SizedBox(height: 24),
                ExpressiveSectionHeader(title: l10n.settingsSectionData),
                ExpressiveGroup(
                  children: [
                    _SettingsRow(
                      icon: Icons.backup_rounded,
                      shape: ExpressiveShapeKind.cookie9,
                      tone: ExpressiveTone.primary,
                      title: l10n.backupTitle,
                      subtitle: l10n.appearanceBackupRestoreHint,
                      onTap: () => _push(
                        context,
                        (_) => BackupPage(backupService: backup),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 24),
              ExpressiveSectionHeader(title: l10n.settingsSectionAbout),
              ExpressiveGroup(
                children: [
                  _SettingsRow(
                    icon: Icons.info_outline_rounded,
                    shape: ExpressiveShapeKind.cookie6,
                    tone: ExpressiveTone.neutral,
                    title: l10n.aboutTitle,
                    subtitle: l10n.aboutVersion(
                      appBuildName ?? '?',
                      appBuildNumber ?? '?',
                    ),
                    onTap: () => _push(context, (_) => const AboutPage()),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _languageName(BuildContext context) =>
      switch (localeController.locale?.languageCode) {
        null => context.l10n.languageSystem,
        'zh' => '简体中文',
        _ => 'English',
      };
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.shape,
    required this.tone,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final ExpressiveShapeKind shape;
  final ExpressiveTone tone;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ExpressiveTile(
      leading: ShapeAvatar(icon: icon, size: 40, shape: shape, tone: tone),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      onTap: onTap,
    );
  }
}
