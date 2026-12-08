import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/l10n/locale_controller.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/core/presentation/system_navigation_insets.dart';
import 'package:conduit/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<void> showLanguageSheet({
  required BuildContext context,
  required LocaleController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (context) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemUiOverlayStyle(Theme.of(context).brightness),
      child: _LanguageSheet(controller: controller),
    ),
  );
}

class _LanguageSheet extends StatelessWidget {
  const _LanguageSheet({required this.controller});

  final LocaleController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return SafeArea(
      bottom: shouldApplyBottomSafeArea(context),
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.languageTitle,
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    l10n.languageSubtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _LanguageOptions(controller: controller),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The language choice as a page, opened from Settings.
class LanguagePage extends StatelessWidget {
  const LanguagePage({required this.controller, super.key});

  final LocaleController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.languageTitle)),
      body: SafeArea(
        top: false,
        bottom: shouldApplyBottomSafeArea(context),
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  context.l10n.languageSubtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _LanguageOptions(controller: controller),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageOptions extends StatelessWidget {
  const _LanguageOptions({required this.controller});

  final LocaleController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LanguageOption(
          label: l10n.languageSystem,
          icon: Icons.phone_android_rounded,
          selected: controller.locale == null,
          radius: expressiveGroupRadius(0, 3),
          onTap: () => controller.setLocale(null),
        ),
        const SizedBox(height: 2),
        // Language names are always rendered in their own language so
        // the list stays readable no matter which one is active.
        _LanguageOption(
          label: 'English',
          icon: Icons.translate_rounded,
          selected: controller.locale?.languageCode == 'en',
          radius: expressiveGroupRadius(1, 3),
          onTap: () => controller.setLocale(const Locale('en')),
        ),
        const SizedBox(height: 2),
        _LanguageOption(
          label: '简体中文',
          icon: Icons.translate_rounded,
          selected: controller.locale?.languageCode == 'zh',
          radius: expressiveGroupRadius(2, 3),
          onTap: () => controller.setLocale(const Locale('zh')),
        ),
      ],
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.radius,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final BorderRadius radius;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final foreground = selected
        ? colorScheme.onPrimaryContainer
        : colorScheme.onSurface;
    return Material(
      color: selected
          ? colorScheme.primaryContainer
          : colorScheme.surfaceContainer,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 18, 10),
            child: Row(
              children: [
                ShapeAvatar(
                  icon: icon,
                  size: 40,
                  shape: ExpressiveShapeKind.cookie6,
                  tone: selected
                      ? ExpressiveTone.solid
                      : ExpressiveTone.neutral,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: foreground,
                    ),
                  ),
                ),
                if (selected)
                  Icon(Icons.check_rounded, size: 22, color: foreground)
                else
                  const SizedBox(width: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
