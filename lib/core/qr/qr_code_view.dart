import 'package:conduit/core/qr/qr_code.dart';
import 'package:flutter/material.dart';

/// [data] as a QR code: dark modules on white with the standard four-module
/// quiet zone, whatever the theme, so any scanner can read it.
class QrCodeView extends StatelessWidget {
  QrCodeView({required String data, super.key}) : _code = QrCode.encode(data);

  final QrCode _code;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(painter: _QrPainter(_code)),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.code);

  final QrCode code;

  static const _quietZone = 4;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final modules = code.size + _quietZone * 2;
    final cell = size.shortestSide / modules;
    final dark = Paint()
      ..color = Colors.black
      ..isAntiAlias = false;
    for (var y = 0; y < code.size; y++) {
      for (var x = 0; x < code.size; x++) {
        if (!code.modules[y][x]) continue;
        canvas.drawRect(
          Rect.fromLTWH(
            (x + _quietZone) * cell,
            (y + _quietZone) * cell,
            cell + 0.5, // no hairline gaps between modules
            cell + 0.5,
          ),
          dark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter oldDelegate) => oldDelegate.code != code;
}
