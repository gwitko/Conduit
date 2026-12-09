import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Material 3 Expressive building blocks shared across Conduit.
///
/// The colours always come from the active [ColorScheme], which is derived
/// from the selected palette, so every palette keeps its identity.

/// Corner radii from the M3 Expressive shape scale.
abstract final class ExpressiveRadii {
  static const double extraSmall = 4;
  static const double small = 8;
  static const double medium = 12;
  static const double large = 16;
  static const double largeIncreased = 20;
  static const double extraLarge = 28;
  static const double extraLargeIncreased = 32;
  static const double extraExtraLarge = 48;

  /// Inner corners of items stacked in a [ExpressiveGroup].
  static const double groupInner = 6;

  /// Outer corners of a [ExpressiveGroup].
  static const double groupOuter = 24;
}

/// Shapes from the M3 Expressive shape library, used for icon avatars so
/// lists get variety instead of identical squares.
enum ExpressiveShapeKind {
  circle,
  cookie4,
  cookie6,
  cookie9,
  clover4,
  softBurst,
  pill,
}

/// A [ShapeBorder] drawing one of the [ExpressiveShapeKind] shapes.
class ExpressiveShape extends OutlinedBorder {
  const ExpressiveShape(this.kind, {super.side});

  final ExpressiveShapeKind kind;

  @override
  ExpressiveShape copyWith({BorderSide? side}) =>
      ExpressiveShape(kind, side: side ?? this.side);

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  @override
  ShapeBorder scale(double t) => ExpressiveShape(kind, side: side.scale(t));

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(side.width), textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    switch (kind) {
      case ExpressiveShapeKind.circle:
        return Path()..addOval(rect);
      case ExpressiveShapeKind.pill:
        return Path()..addRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(rect.shortestSide / 2)),
        );
      case ExpressiveShapeKind.cookie4:
        return _wavy(rect, lobes: 4, depth: 0.10);
      case ExpressiveShapeKind.cookie6:
        return _wavy(rect, lobes: 6, depth: 0.08);
      case ExpressiveShapeKind.cookie9:
        return _wavy(rect, lobes: 9, depth: 0.06);
      case ExpressiveShapeKind.clover4:
        return _wavy(rect, lobes: 4, depth: 0.20, sharpness: 2);
      case ExpressiveShapeKind.softBurst:
        return _wavy(rect, lobes: 10, depth: 0.09, sharpness: 1.4);
    }
  }

  /// A circle whose radius is modulated by a cosine, giving rounded lobes.
  static Path _wavy(
    Rect rect, {
    required int lobes,
    required double depth,
    double sharpness = 1,
  }) {
    final center = rect.center;
    final radius = rect.shortestSide / 2;
    const steps = 180;
    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final angle = 2 * math.pi * i / steps - math.pi / 2;
      final wave = (1 + math.cos(lobes * angle)) / 2;
      final shaped = math.pow(wave, sharpness).toDouble();
      final r = radius * (1 - depth + depth * shaped);
      final point = center + Offset(math.cos(angle) * r, math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width == 0) return;
    canvas.drawPath(getOuterPath(rect), side.toPaint());
  }

  @override
  bool operator ==(Object other) =>
      other is ExpressiveShape && other.kind == kind && other.side == side;

  @override
  int get hashCode => Object.hash(kind, side);
}

/// Tonal colour roles for avatars, chips and highlights.
enum ExpressiveTone {
  primary,
  secondary,
  tertiary,
  neutral,
  error,

  /// Solid primary, for the one item that is live or selected.
  solid,
}

extension ExpressiveToneColors on ExpressiveTone {
  Color container(ColorScheme scheme) => switch (this) {
    ExpressiveTone.primary => scheme.primaryContainer,
    ExpressiveTone.secondary => scheme.secondaryContainer,
    ExpressiveTone.tertiary => scheme.tertiaryContainer,
    ExpressiveTone.neutral => scheme.surfaceContainerHighest,
    ExpressiveTone.error => scheme.errorContainer,
    ExpressiveTone.solid => scheme.primary,
  };

  Color onContainer(ColorScheme scheme) => switch (this) {
    ExpressiveTone.primary => scheme.onPrimaryContainer,
    ExpressiveTone.secondary => scheme.onSecondaryContainer,
    ExpressiveTone.tertiary => scheme.onTertiaryContainer,
    ExpressiveTone.neutral => scheme.onSurfaceVariant,
    ExpressiveTone.error => scheme.onErrorContainer,
    ExpressiveTone.solid => scheme.onPrimary,
  };
}

/// An icon inside an expressive shape, filled with a tonal container colour.
class ShapeAvatar extends StatelessWidget {
  const ShapeAvatar({
    required this.icon,
    super.key,
    this.shape = ExpressiveShapeKind.cookie9,
    this.tone = ExpressiveTone.primary,
    this.size = 48,
    this.iconSize,
  });

  final IconData icon;
  final ExpressiveShapeKind shape;
  final ExpressiveTone tone;
  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: tone.container(scheme),
          shape: ExpressiveShape(shape),
        ),
        child: Icon(
          icon,
          size: iconSize ?? size * 0.46,
          color: tone.onContainer(scheme),
        ),
      ),
    );
  }
}

/// Corner radii for item [index] of [count] stacked items: large outer
/// corners on the group, small ones between items (M3 Expressive lists).
BorderRadius expressiveGroupRadius(int index, int count) {
  const outer = Radius.circular(ExpressiveRadii.groupOuter);
  const inner = Radius.circular(ExpressiveRadii.groupInner);
  final first = index == 0;
  final last = index == count - 1;
  return BorderRadius.vertical(
    top: first ? outer : inner,
    bottom: last ? outer : inner,
  );
}

/// Stacks [children] as one M3 Expressive group: each child sits on its own
/// tonal surface, separated by a small gap, with the group's outer corners
/// rounded more than the inner ones.
class ExpressiveGroup extends StatelessWidget {
  const ExpressiveGroup({
    required this.children,
    super.key,
    this.gap = 2,
    this.color,
  });

  final List<Widget> children;
  final double gap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(height: gap),
          Material(
            color: color ?? scheme.surfaceContainer,
            borderRadius: expressiveGroupRadius(i, children.length),
            clipBehavior: Clip.antiAlias,
            child: children[i],
          ),
        ],
      ],
    );
  }
}

/// One tappable surface in an [ExpressiveGroup] or on its own.
class ExpressiveTile extends StatelessWidget {
  const ExpressiveTile({
    required this.title,
    super.key,
    this.leading,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 12, 14),
  });

  final Widget? leading;
  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 16)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  DefaultTextStyle.merge(
                    style: theme.textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    child: title,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    DefaultTextStyle.merge(
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      child: subtitle!,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
      ),
    );
  }
}

/// A section title in the M3 style: emphasized title plus optional
/// supporting text and action.
class ExpressiveSectionHeader extends StatelessWidget {
  const ExpressiveSectionHeader({
    required this.title,
    super.key,
    this.subtitle,
    this.action,
    this.padding = const EdgeInsets.fromLTRB(4, 0, 4, 12),
  });

  final String title;
  final String? subtitle;
  final Widget? action;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: subtitle == null
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleLarge),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

/// A small tonal label, for statuses and metadata. No outline.
class TonalPill extends StatelessWidget {
  const TonalPill({
    required this.label,
    super.key,
    this.icon,
    this.tone = ExpressiveTone.neutral,
    this.color,
    this.onTap,
    this.selected = false,
  });

  final String label;
  final IconData? icon;
  final ExpressiveTone tone;

  /// Overrides the tone with a custom accent, e.g. success or warning.
  final Color? color;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final effectiveTone = selected ? ExpressiveTone.primary : tone;
    final background = color != null
        ? Color.alphaBlend(
            color!.withValues(alpha: 0.18),
            scheme.surfaceContainer,
          )
        : effectiveTone.container(scheme);
    final foreground = color ?? effectiveTone.onContainer(scheme);
    return Material(
      color: background,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(icon == null ? 10 : 8, 4, 10, 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: foreground),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(color: foreground),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
