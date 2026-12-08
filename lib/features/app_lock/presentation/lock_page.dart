import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/conduit_brand.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/core/presentation/system_navigation_insets.dart';
import 'package:conduit/core/presentation/theme_sheet.dart';
import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/features/app_lock/presentation/app_lock_controller.dart';
import 'package:flutter/material.dart';

class LockPage extends StatefulWidget {
  const LockPage({
    required this.controller,
    required this.themeController,
    super.key,
  });

  final AppLockController controller;
  final ThemeController themeController;

  @override
  State<LockPage> createState() => _LockPageState();
}

class _LockPageState extends State<LockPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.controller.unlock(context.l10n),
    );
  }

  String? _noticeText(AppLocalizations l10n) =>
      switch (widget.controller.notice) {
        AppLockNotice.deviceNotConfigured => l10n.lockNoticeNotConfigured,
        AppLockNotice.cancelled => l10n.lockNoticeCancelled,
        AppLockNotice.deviceUnavailable => l10n.lockNoticeUnavailable,
        null => null,
      };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.controller, widget.themeController]),
      builder: (context, _) {
        final status = widget.controller.status;
        final checking = status == AppLockStatus.checking;
        final unavailable = status == AppLockStatus.unavailable;
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final palette = widget.themeController.palette;

        return Scaffold(
          body: ConduitBackdrop(
            palette: palette,
            child: SafeArea(
              bottom: shouldApplyBottomSafeArea(context),
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.topRight,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: IconButton.filledTonal(
                        tooltip: context.l10n.appearanceTitle,
                        icon: const Icon(Icons.palette_outlined),
                        onPressed: () => showQuickAppearanceSheet(
                          context: context,
                          controller: widget.themeController,
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 380),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _UnlockHero(
                              checking: checking,
                              unavailable: unavailable,
                            ),
                            const SizedBox(height: 28),
                            Text(
                              'Conduit',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _noticeText(context.l10n) ??
                                  context.l10n.lockSubtitle,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: unavailable
                                    ? colorScheme.error
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 32),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: checking
                                    ? null
                                    : () => widget.controller.unlock(
                                        context.l10n,
                                      ),
                                icon: checking
                                    ? SizedBox.square(
                                        dimension: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.4,
                                          color: colorScheme.onPrimary,
                                        ),
                                      )
                                    : const Icon(Icons.lock_open_rounded),
                                label: Text(
                                  unavailable
                                      ? context.l10n.actionRetry
                                      : context.l10n.actionUnlock,
                                ),
                              ),
                            ),
                            if (unavailable) ...[
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                child: TextButton(
                                  onPressed:
                                      widget.controller.continueWithoutAuth,
                                  child: Text(
                                    context.l10n.lockContinueWithoutAuth,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        context.l10n.lockFooter,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _UnlockHero extends StatelessWidget {
  const _UnlockHero({required this.checking, required this.unavailable});

  final bool checking;
  final bool unavailable;

  @override
  Widget build(BuildContext context) {
    return ShapeAvatar(
      icon: unavailable
          ? Icons.gpp_maybe_outlined
          : (checking ? Icons.hourglass_top_rounded : Icons.lock_rounded),
      size: 136,
      iconSize: 56,
      tone: unavailable ? ExpressiveTone.error : ExpressiveTone.primary,
    );
  }
}
