import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/core/theme/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTheme {
  const AppTheme._();

  static SystemUiOverlayStyle systemUiOverlayStyle(Brightness brightness) {
    final iconBrightness = brightness == Brightness.dark
        ? Brightness.light
        : Brightness.dark;
    return (brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark)
        .copyWith(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: iconBrightness,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarDividerColor: Colors.transparent,
          systemNavigationBarIconBrightness: iconBrightness,
          systemNavigationBarContrastEnforced: false,
        );
  }

  /// Readable text colour on top of [background].
  static Color _on(Color background, Color dark, Color light) =>
      ThemeData.estimateBrightnessForColor(background) == Brightness.dark
      ? light
      : dark;

  /// Maps a palette onto the Material 3 colour roles. The palette's own
  /// colours stay in charge: canvas is the surface, its panels are the
  /// surface containers, and its accents become the tonal roles.
  static ColorScheme colorSchemeFor(AppPalette palette, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final canvas = palette.canvasFor(brightness);
    final panel = palette.panelFor(brightness);
    final panelElevated = palette.panelElevatedFor(brightness);
    final foreground = palette.foregroundFor(brightness);
    final muted = palette.mutedForegroundFor(brightness);
    final accent = palette.accent;
    final accent2 = palette.accentSecondary;
    final tertiary = palette.success;

    Color container(Color tint) =>
        Color.alphaBlend(tint.withValues(alpha: dark ? 0.26 : 0.20), panel);
    Color onContainer(Color tint) => dark
        ? Color.lerp(tint, Colors.white, 0.55)!
        : Color.lerp(tint, Colors.black, 0.62)!;

    final base = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
    );
    return base.copyWith(
      primary: accent,
      onPrimary: _on(accent, palette.canvas, Colors.white),
      primaryContainer: container(accent),
      onPrimaryContainer: onContainer(accent),
      primaryFixed: container(accent),
      onPrimaryFixed: onContainer(accent),
      inversePrimary: dark
          ? Color.lerp(accent, Colors.black, 0.45)
          : Color.lerp(accent, Colors.white, 0.45),
      secondary: accent2,
      onSecondary: _on(accent2, palette.canvas, Colors.white),
      secondaryContainer: container(accent2),
      onSecondaryContainer: onContainer(accent2),
      tertiary: tertiary,
      onTertiary: _on(tertiary, palette.canvas, Colors.white),
      tertiaryContainer: container(tertiary),
      onTertiaryContainer: onContainer(tertiary),
      error: palette.danger,
      onError: _on(palette.danger, palette.canvas, Colors.white),
      errorContainer: container(palette.danger),
      onErrorContainer: onContainer(palette.danger),
      surface: canvas,
      onSurface: foreground,
      onSurfaceVariant: muted,
      surfaceDim: canvas,
      surfaceBright: panelElevated,
      surfaceContainerLowest: canvas,
      surfaceContainerLow: Color.lerp(canvas, panel, 0.5),
      surfaceContainer: panel,
      surfaceContainerHigh: panelElevated,
      surfaceContainerHighest: Color.lerp(
        panelElevated,
        foreground,
        dark ? 0.06 : 0.04,
      ),
      outline: palette.borderFor(brightness),
      outlineVariant: palette.hairlineFor(brightness),
      inverseSurface: foreground,
      onInverseSurface: canvas,
      surfaceTint: Colors.transparent,
      shadow: Colors.black,
      scrim: Colors.black,
    );
  }

  static ThemeData build({
    required Brightness brightness,
    required AppPalette palette,
  }) {
    final scheme = colorSchemeFor(palette, brightness);
    final textTheme = _buildTextTheme(
      foreground: scheme.onSurface,
      muted: scheme.onSurfaceVariant,
      subtle: palette.subtleForegroundFor(brightness),
    );
    const stadium = StadiumBorder();
    RoundedRectangleBorder rounded(double radius) =>
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
    final buttonText = textTheme.labelLarge?.copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
    );
    OutlineInputBorder field(Color color, [double width = 0]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(ExpressiveRadii.large),
          borderSide: width == 0
              ? BorderSide.none
              : BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surface,
      splashFactory: InkSparkle.splashFactory,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      iconTheme: IconThemeData(color: scheme.onSurfaceVariant, size: 24),
      primaryIconTheme: IconThemeData(color: scheme.onSurface),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: systemUiOverlayStyle(brightness),
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: rounded(ExpressiveRadii.groupOuter),
      ),
      listTileTheme: ListTileThemeData(
        shape: rounded(ExpressiveRadii.large),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        iconColor: scheme.onSurfaceVariant,
        titleTextStyle: textTheme.titleMedium,
        subtitleTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: rounded(ExpressiveRadii.extraLarge),
        titleTextStyle: textTheme.headlineSmall,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: scheme.surfaceContainerLow,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: scheme.onSurfaceVariant.withValues(alpha: 0.5),
        dragHandleSize: const Size(32, 4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(ExpressiveRadii.extraLarge),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: field(Colors.transparent),
        enabledBorder: field(Colors.transparent),
        disabledBorder: field(Colors.transparent),
        focusedBorder: field(scheme.primary, 2),
        errorBorder: field(scheme.error, 1.5),
        focusedErrorBorder: field(scheme.error, 2),
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        hintStyle: textTheme.bodyLarge?.copyWith(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
        ),
        labelStyle: textTheme.bodyLarge?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        floatingLabelStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.primary,
        ),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: stadium,
          textStyle: buttonText,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: stadium,
          textStyle: buttonText,
          backgroundColor: scheme.surfaceContainerLow,
          foregroundColor: scheme.primary,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 44),
          shape: stadium,
          textStyle: buttonText,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: stadium,
          textStyle: buttonText,
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outline),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: scheme.onSurfaceVariant),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.secondaryContainer,
        foregroundColor: scheme.onSecondaryContainer,
        elevation: 3,
        focusElevation: 3,
        hoverElevation: 4,
        highlightElevation: 3,
        shape: rounded(ExpressiveRadii.largeIncreased),
        extendedSizeConstraints: const BoxConstraints.tightFor(height: 64),
        extendedPadding: const EdgeInsets.symmetric(horizontal: 24),
        extendedIconLabelSpacing: 12,
        extendedTextStyle: textTheme.titleMedium?.copyWith(
          height: 1,
          leadingDistribution: TextLeadingDistribution.even,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        shape: rounded(ExpressiveRadii.large),
        textStyle: textTheme.bodyLarge,
        labelTextStyle: WidgetStatePropertyAll(textTheme.bodyLarge),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainerHigh),
          shape: WidgetStatePropertyAll(rounded(ExpressiveRadii.large)),
          elevation: const WidgetStatePropertyAll(3),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        selectedColor: scheme.secondaryContainer,
        checkmarkColor: scheme.onSecondaryContainer,
        side: BorderSide.none,
        labelStyle: textTheme.labelLarge?.copyWith(color: scheme.onSurface),
        secondaryLabelStyle: textTheme.labelLarge?.copyWith(
          color: scheme.onSecondaryContainer,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        shape: rounded(ExpressiveRadii.small + 2),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: scheme.surfaceContainerHigh,
          foregroundColor: scheme.onSurfaceVariant,
          selectedBackgroundColor: scheme.secondaryContainer,
          selectedForegroundColor: scheme.onSecondaryContainer,
          side: BorderSide.none,
          shape: stadium,
          minimumSize: const Size(48, 44),
          textStyle: textTheme.labelLarge,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbIcon: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? const Icon(Icons.check_rounded)
              : null,
        ),
      ),
      sliderTheme: SliderThemeData(
        // ignore: deprecated_member_use
        year2023: false,
        activeTrackColor: scheme.primary,
        inactiveTrackColor: scheme.secondaryContainer,
        thumbColor: scheme.primary,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        // ignore: deprecated_member_use
        year2023: false,
        color: scheme.primary,
        linearTrackColor: scheme.secondaryContainer,
        circularTrackColor: scheme.secondaryContainer,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        space: 1,
        thickness: 1,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: BorderRadius.circular(ExpressiveRadii.small),
        ),
        textStyle: textTheme.bodySmall?.copyWith(
          color: scheme.onInverseSurface,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        actionTextColor: scheme.inversePrimary,
        behavior: SnackBarBehavior.floating,
        elevation: 3,
        shape: rounded(ExpressiveRadii.large),
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: scheme.primary,
        textColor: scheme.onPrimary,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(
          scheme.onSurfaceVariant.withValues(alpha: 0.4),
        ),
        thickness: const WidgetStatePropertyAll(4),
        radius: const Radius.circular(4),
      ),
    );
  }

  /// The M3 type scale, with the emphasized (heavier) weights M3
  /// Expressive uses for display, headline and title roles.
  static TextTheme _buildTextTheme({
    required Color foreground,
    required Color muted,
    required Color subtle,
  }) {
    TextStyle style(
      double size,
      double height,
      FontWeight weight, {
      double spacing = 0,
      Color? color,
    }) => TextStyle(
      color: color ?? foreground,
      fontSize: size,
      height: height / size,
      // Split the extra line height evenly above and below the glyphs, so
      // labels sit centred beside icons in buttons and chips rather than
      // riding high or low with the font's ascent and descent.
      leadingDistribution: TextLeadingDistribution.even,
      fontWeight: weight,
      letterSpacing: spacing,
    );
    return TextTheme(
      displayLarge: style(57, 64, FontWeight.w600, spacing: -0.5),
      displayMedium: style(45, 52, FontWeight.w600, spacing: -0.25),
      displaySmall: style(36, 44, FontWeight.w600),
      headlineLarge: style(32, 40, FontWeight.w600),
      headlineMedium: style(28, 36, FontWeight.w600),
      headlineSmall: style(24, 32, FontWeight.w600),
      titleLarge: style(22, 28, FontWeight.w600),
      titleMedium: style(16, 24, FontWeight.w600, spacing: 0.1),
      titleSmall: style(14, 20, FontWeight.w600, spacing: 0.1),
      bodyLarge: style(16, 24, FontWeight.w400, spacing: 0.2),
      bodyMedium: style(14, 20, FontWeight.w400, spacing: 0.2),
      bodySmall: style(12, 16, FontWeight.w400, spacing: 0.3, color: muted),
      labelLarge: style(14, 20, FontWeight.w600, spacing: 0.1),
      labelMedium: style(12, 16, FontWeight.w600, spacing: 0.4, color: muted),
      labelSmall: style(11, 16, FontWeight.w600, spacing: 0.5, color: subtle),
    );
  }
}
