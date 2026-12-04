import 'package:flutter/material.dart';
import 'package:strack_rec/theme/app_colors.dart';

class FitaAlarmIcon extends StatelessWidget {
  const FitaAlarmIcon({
    super.key,
    required this.isActive,
    required this.onPlaySound,
  });

  final bool isActive;
  final VoidCallback onPlaySound;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPlaySound,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 46,
        height: 46,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive ? Colors.white : const Color(0xFFF2F2F7),
                border: isActive
                    ? Border.all(color: AppColors.primary.withAlpha(100))
                    : null,
              ),
              child: const CustomPaint(
                painter: _ProximityWavesPainter(),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      top: 5,
                      child: Icon(
                        Icons.location_on,
                        size: 22,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: const Icon(
                  Icons.volume_up,
                  size: 11,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProximityWavesPainter extends CustomPainter {
  const _ProximityWavesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black87
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final centerX = size.width / 2;
    final baseY = size.height * 0.72;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(centerX, baseY), width: 17, height: 6.5),
      -0.65,
      4.44,
      false,
      paint,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(centerX, baseY + 1.5),
        width: 28,
        height: 11,
      ),
      -0.55,
      4.24,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ProximityWavesPainter oldDelegate) => false;
}
