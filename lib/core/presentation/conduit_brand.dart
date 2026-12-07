import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/theme/app_palette.dart';
import 'package:flutter/material.dart';

class ConduitWordmark extends StatelessWidget {
  const ConduitWordmark({
    super.key,
    this.size = 28,
    this.showSubtitle = false,
    this.subtitle,
  });

  final double size;
  final bool showSubtitle;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConduitGlyph(size: size * 0.95),
        SizedBox(width: size * 0.4),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Conduit',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontSize: size * 0.78,
                height: 1,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (showSubtitle) ...[
              SizedBox(height: size * 0.18),
              Text(
                subtitle ?? context.l10n.brandTagline,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontSize: size * 0.4,
                  color: theme.colorScheme.onSurfaceVariant,
                  letterSpacing: 0.6,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class ConduitGlyph extends StatelessWidget {
  const ConduitGlyph({super.key, this.size = 28, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? Theme.of(context).colorScheme.primary;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GlyphPainter(tint)),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = w * 0.1;

    final front = Path()
      ..moveTo(w * 0.264, h * 0.721)
      ..lineTo(w * 0.498, h * 0.5)
      ..lineTo(w * 0.264, h * 0.279);
    final back = Path()
      ..moveTo(w * 0.512, h * 0.721)
      ..lineTo(w * 0.746, h * 0.5)
      ..lineTo(w * 0.512, h * 0.279);

    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(back, base..color = color.withValues(alpha: 0.62));
    canvas.drawPath(front, base..color = color);
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) => oldDelegate.color != color;
}

/// The screen background: the palette's flat surface, as M3 asks.
class ConduitBackdrop extends StatelessWidget {
  const ConduitBackdrop({
    required this.palette,
    required this.child,
    super.key,
  });

  final AppPalette palette;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: palette.canvasFor(Theme.of(context).brightness),
      child: child,
    );
  }
}

class ConduitStatusPill extends StatelessWidget {
  const ConduitStatusPill({
    required this.label,
    required this.color,
    super.key,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: Color.alphaBlend(
          color.withValues(alpha: 0.18),
          theme.colorScheme.surfaceContainer,
        ),
        shape: const StadiumBorder(),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(icon == null ? 10 : 8, 4, 10, 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
            ] else ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

/// A list subheader in the M3 style: primary-coloured label text.
class ConduitSectionLabel extends StatelessWidget {
  const ConduitSectionLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      label,
      style: theme.textTheme.labelLarge?.copyWith(
        color: theme.colorScheme.primary,
      ),
    );
  }
}
