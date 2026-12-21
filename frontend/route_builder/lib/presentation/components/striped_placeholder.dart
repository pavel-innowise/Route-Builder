import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// The design's 135° striped pattern (6 px stripes) used while a photo loads.
class StripedPlaceholder extends StatelessWidget {
  const StripedPlaceholder({super.key});

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(painter: _StripesPainter(), child: SizedBox.expand());
}

class _StripesPainter extends CustomPainter {
  const _StripesPainter();

  static const double _stripe = 6;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = AppColors.photoStripeB,
    );
    final paint = Paint()
      ..color = AppColors.photoStripeA
      ..strokeWidth = _stripe
      ..style = PaintingStyle.stroke;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final extent = size.width + size.height;
    // Diagonal lines going down-left (135°), one every 12 px along the axis.
    for (var d = -size.height; d < extent; d += _stripe * 2 * 1.4142) {
      canvas.drawLine(
        Offset(d, 0),
        Offset(d - size.height, size.height),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StripesPainter old) => false;
}
