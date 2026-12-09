import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/core/presentation/key_rows_editor.dart';
import 'package:conduit/core/presentation/support_link.dart';
import 'package:conduit/core/presentation/system_navigation_insets.dart';
import 'package:conduit/core/theme/app_palette.dart';
import 'package:conduit/core/theme/app_theme.dart';
import 'package:conduit/core/theme/terminal_appearance.dart';
import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/features/snippets/presentation/snippet_editor.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The quick look settings, light or dark and the palette, for the lock
/// screen. Everything else lives in Settings.
Future<void> showQuickAppearanceSheet({
  required BuildContext context,
  required ThemeController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemUiOverlayStyle(Theme.of(context).brightness),
      child: _QuickAppearanceSheet(controller: controller),
    ),
  );
}

/// Gap between the sections of the appearance settings.
const double _sectionGap = 28;

class _QuickAppearanceSheet extends StatelessWidget {
  const _QuickAppearanceSheet({required this.controller});

  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.92,
          builder: (context, scrollController) {
            return SafeArea(
              bottom: shouldApplyBottomSafeArea(context),
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      context.l10n.appearanceTitle,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ExpressiveSectionHeader(
                    title: context.l10n.appearanceSectionMode,
                  ),
                  _ModeSelector(controller: controller),
                  const SizedBox(height: _sectionGap),
                  ExpressiveSectionHeader(
                    title: context.l10n.appearanceSectionPalette,
                  ),
                  _PaletteGrid(controller: controller),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/// One settings page: a back arrow, the title, and [children] in a list
/// that rebuilds when [controller] changes.
class _ThemeSettingsPage extends StatelessWidget {
  const _ThemeSettingsPage({
    required this.title,
    required this.controller,
    required this.children,
  });

  final String title;
  final ThemeController controller;
  final List<Widget> Function(BuildContext context) children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        top: false,
        bottom: shouldApplyBottomSafeArea(context),
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: children(context),
          ),
        ),
      ),
    );
  }
}

/// Theme mode, palette and the home screen, opened from Settings.
class AppearancePage extends StatelessWidget {
  const AppearancePage({required this.controller, super.key});

  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    return _ThemeSettingsPage(
      title: context.l10n.appearanceTitle,
      controller: controller,
      children: (context) => [
        ExpressiveSectionHeader(title: context.l10n.appearanceSectionMode),
        _ModeSelector(controller: controller),
        if (defaultTargetPlatform == TargetPlatform.android) ...[
          const SizedBox(height: _sectionGap),
          ExpressiveSectionHeader(title: context.l10n.appearanceSectionHome),
          _HomeAppearanceControls(controller: controller),
        ],
        const SizedBox(height: _sectionGap),
        ExpressiveSectionHeader(title: context.l10n.appearanceSectionPalette),
        _PaletteGrid(controller: controller),
        _SupportCard(palette: controller.palette),
      ],
    );
  }
}

/// Font, extra key rows, mouse and tab behaviour, opened from Settings.
class TerminalSettingsPage extends StatelessWidget {
  const TerminalSettingsPage({required this.controller, super.key});

  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    return _ThemeSettingsPage(
      title: context.l10n.appearanceSectionTerminal,
      controller: controller,
      children: (context) => [
        _TerminalAppearanceControls(controller: controller),
      ],
    );
  }
}

class _PaletteGrid extends StatelessWidget {
  const _PaletteGrid({required this.controller});

  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.2,
      ),
      itemCount: AppPalette.values.length,
      itemBuilder: (context, index) {
        final palette = AppPalette.values[index];
        return _PaletteCard(
          palette: palette,
          selected: controller.palette == palette,
          onTap: () => controller.setPalette(palette),
        );
      },
    );
  }
}

/// A lone settings surface: a tonal card with the large outer radius.
class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(ExpressiveRadii.groupOuter),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// The leading icon of a settings row.
class _SettingIcon extends StatelessWidget {
  const _SettingIcon(
    this.icon, {
    this.shape = ExpressiveShapeKind.cookie6,
    this.tone = ExpressiveTone.secondary,
  });

  final IconData icon;
  final ExpressiveShapeKind shape;
  final ExpressiveTone tone;

  @override
  Widget build(BuildContext context) {
    return ShapeAvatar(icon: icon, shape: shape, tone: tone, size: 40);
  }
}

/// A short tonal value badge, e.g. the current font size.
class _ValueBadge extends StatelessWidget {
  const _ValueBadge(this.value);

  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Material(
      color: colorScheme.primaryContainer,
      shape: const StadiumBorder(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Text(
          value,
          style: theme.textTheme.labelLarge?.copyWith(
            color: colorScheme.onPrimaryContainer,
          ),
        ),
      ),
    );
  }
}

class _HomeAppearanceControls extends StatelessWidget {
  const _HomeAppearanceControls({required this.controller});

  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      child: SwitchListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
        secondary: const _SettingIcon(
          Icons.terminal_rounded,
          shape: ExpressiveShapeKind.clover4,
          tone: ExpressiveTone.tertiary,
        ),
        title: Text(context.l10n.appearanceShowLocalShell),
        subtitle: Text(context.l10n.appearanceShowLocalShellHint),
        value: controller.showLocalShell,
        onChanged: controller.setShowLocalShell,
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  const _ModeSelector({required this.controller});

  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<ThemeMode>(
        segments: [
          ButtonSegment(
            value: ThemeMode.system,
            icon: const Icon(Icons.brightness_auto_rounded),
            label: Text(context.l10n.appearanceThemeSystem),
          ),
          ButtonSegment(
            value: ThemeMode.dark,
            icon: const Icon(Icons.dark_mode_rounded),
            label: Text(context.l10n.appearanceThemeDark),
          ),
          ButtonSegment(
            value: ThemeMode.light,
            icon: const Icon(Icons.light_mode_rounded),
            label: Text(context.l10n.appearanceThemeLight),
          ),
        ],
        selected: {controller.themeMode},
        onSelectionChanged: (selection) =>
            controller.setThemeMode(selection.single),
      ),
    );
  }
}

class _TerminalAppearanceControls extends StatelessWidget {
  const _TerminalAppearanceControls({required this.controller});

  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<TerminalFontOption>(
          segments: [
            for (final font in TerminalFontOption.values)
              ButtonSegment(
                value: font,
                icon: Icon(
                  font == TerminalFontOption.atkynsonNerdFont
                      ? Icons.extension_rounded
                      : Icons.terminal_rounded,
                ),
                label: Text(font.labelOf(context.l10n)),
              ),
          ],
          selected: {controller.terminalFont},
          onSelectionChanged: (selection) =>
              controller.setTerminalFont(selection.single),
        ),
        const SizedBox(height: 16),
        ExpressiveGroup(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const _SettingIcon(Icons.format_size_rounded),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          context.l10n.appearanceFontSize,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      _ValueBadge(
                        controller.terminalFontSize.toStringAsFixed(1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Slider(
                    min: terminalFontSizeMin,
                    max: terminalFontSizeMax,
                    divisions: terminalFontSizeDivisions,
                    value: clampTerminalFontSize(controller.terminalFontSize),
                    label: controller.terminalFontSize.toStringAsFixed(1),
                    onChanged: controller.setTerminalFontSize,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 64,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(
                        ExpressiveRadii.large,
                      ),
                    ),
                    child: Text(
                      r'  ~/conduit  ❯ git status',
                      style: TextStyle(
                        fontFamily: controller.terminalFont.fontFamily,
                        fontSize: controller.terminalFontSize,
                        color: colorScheme.onSurface,
                        letterSpacing: 0,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Row(
                children: [
                  const _SettingIcon(
                    Icons.keyboard_command_key_rounded,
                    shape: ExpressiveShapeKind.cookie4,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      context.l10n.appearanceKeyRows,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  _ValueBadge('${controller.terminalKeyboardRows.length}'),
                  const SizedBox(width: 4),
                  TextButton.icon(
                    onPressed: () =>
                        showTerminalKeyRowsEditor(context, controller),
                    icon: const Icon(Icons.tune_rounded),
                    label: Text(context.l10n.actionEdit),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const _SettingIcon(
                        Icons.keyboard_return_rounded,
                        shape: ExpressiveShapeKind.circle,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.appearanceEnterSends,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              controller.terminalEnterSequence.descriptionOf(
                                context.l10n,
                              ),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SegmentedButton<TerminalEnterSequence>(
                    segments: [
                      for (final sequence in TerminalEnterSequence.values)
                        ButtonSegment<TerminalEnterSequence>(
                          value: sequence,
                          label: Text(sequence.label),
                        ),
                    ],
                    selected: {controller.terminalEnterSequence},
                    onSelectionChanged: (selection) {
                      controller.setTerminalEnterSequence(selection.single);
                    },
                  ),
                ],
              ),
            ),
            SwitchListTile(
              contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
              secondary: const _SettingIcon(
                Icons.mouse_rounded,
                shape: ExpressiveShapeKind.softBurst,
              ),
              title: Text(context.l10n.appearanceSendMouseTaps),
              subtitle: Text(context.l10n.appearanceSendMouseTapsHint),
              value: controller.terminalMouseInput,
              onChanged: controller.setTerminalMouseInput,
            ),
            SwitchListTile(
              contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
              secondary: const _SettingIcon(
                Icons.logout_rounded,
                shape: ExpressiveShapeKind.cookie4,
              ),
              title: Text(context.l10n.appearanceCloseTabOnExit),
              subtitle: Text(context.l10n.appearanceCloseTabOnExitHint),
              value: controller.closeTabOnExit,
              onChanged: controller.setCloseTabOnExit,
            ),
            SwitchListTile(
              contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
              secondary: const _SettingIcon(
                Icons.mic_none_rounded,
                shape: ExpressiveShapeKind.cookie4,
              ),
              title: Text(context.l10n.appearanceComposeVoiceButton),
              subtitle: Text(context.l10n.appearanceComposeVoiceButtonHint),
              value: controller.composeVoiceButton,
              onChanged: controller.setComposeVoiceButton,
            ),
          ],
        ),
        const SizedBox(height: 24),
        SnippetListEditor(
          title: context.l10n.appearanceGlobalSnippets,
          caption: context.l10n.appearanceGlobalSnippetsHint,
          snippets: controller.terminalSnippets,
          onChanged: controller.setTerminalSnippets,
        ),
      ],
    );
  }
}

/// Ko-fi call to action at the end of the theme grid, drawn in the selected
/// palette's accents. Only shown in builds allowed to link to outside tips.
class _SupportCard extends StatefulWidget {
  const _SupportCard({required this.palette});

  final AppPalette palette;

  @override
  State<_SupportCard> createState() => _SupportCardState();
}

class _SupportCardState extends State<_SupportCard> {
  late final Future<bool> _available = SupportLink.available();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _available,
      builder: (context, snapshot) {
        if (snapshot.data != true) return const SizedBox.shrink();
        final palette = widget.palette;
        final start = palette.accent;
        final end = palette.accentSecondary;
        final onAccent =
            ThemeData.estimateBrightnessForColor(
                  Color.lerp(start, end, 0.5)!,
                ) ==
                Brightness.dark
            ? Colors.white
            : const Color(0xFF111111);
        final l10n = context.l10n;
        return Padding(
          padding: const EdgeInsets.only(top: 24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: start.withValues(alpha: 0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(28),
              clipBehavior: Clip.antiAlias,
              child: Ink(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [start, end],
                  ),
                ),
                child: InkWell(
                  onTap: SupportLink.open,
                  child: Stack(
                    children: [
                      Positioned(
                        top: -40,
                        right: -30,
                        child: _Glow(size: 140, color: onAccent),
                      ),
                      Positioned(
                        bottom: -50,
                        left: -40,
                        child: _Glow(size: 120, color: onAccent),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                        child: Row(
                          children: [
                            Icon(
                              Icons.local_cafe_rounded,
                              color: onAccent,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                l10n.supportButton,
                                style: TextStyle(
                                  color: onAccent,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            Text(
                              'Ko-fi',
                              style: TextStyle(
                                color: onAccent.withValues(alpha: 0.8),
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_outward_rounded,
                              size: 18,
                              color: onAccent.withValues(alpha: 0.8),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

class _PaletteCard extends StatelessWidget {
  const _PaletteCard({
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  final AppPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    // The selected card gets an M3 selection ring with a gap; unselected
    // cards have no outline. The body previews the palette's own colours.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(ExpressiveRadii.groupOuter),
        border: Border.all(
          color: selected ? colorScheme.primary : Colors.transparent,
          width: 3,
        ),
      ),
      child: Material(
        color: palette.canvas,
        borderRadius: BorderRadius.circular(
          selected ? ExpressiveRadii.large : ExpressiveRadii.largeIncreased,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox.square(
                            dimension: 22,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: palette.accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (selected)
                            const ShapeAvatar(
                              icon: Icons.check_rounded,
                              size: 26,
                              tone: ExpressiveTone.solid,
                            ),
                        ],
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          _Swatch(color: palette.accent),
                          const SizedBox(width: 4),
                          _Swatch(color: palette.accentSecondary),
                          const SizedBox(width: 4),
                          _Swatch(color: palette.success),
                          const SizedBox(width: 4),
                          _Swatch(color: palette.warning),
                          const SizedBox(width: 4),
                          _Swatch(color: palette.danger),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Ink(
                color: palette.panelElevated,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      palette.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: palette.foreground,
                      ),
                    ),
                    Text(
                      palette.captionOf(context.l10n),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: palette.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
