import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/calculator_service.dart';
import 'glass_card.dart';

class PhaseVectorGraph extends StatelessWidget {
  const PhaseVectorGraph({
    super.key,
    required this.arusA,
    required this.arusB,
    required this.arusC,
    required this.isLight,
  });

  final double arusA;
  final double arusB;
  final double arusC;
  final bool isLight;

  double get neutralCurrent =>
      CalculatorService.neutralCurrent(arusA, arusB, arusC);

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      isLight: isLight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final graphSize = math
              .min(
                420.0,
                math.max(1.0, constraints.maxWidth - 8),
              )
              .toDouble();
          final fourAcross = constraints.maxWidth >= 520;
          final metricWidth = fourAcross
              ? (constraints.maxWidth - 18) / 4
              : (constraints.maxWidth - 6) / 2;

          return Column(
            children: [
              Text(
                'SIMULATOR VEKTOR ARUS 3-PHASE',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w800,
                  color: isLight
                      ? const Color(0xFF64748B)
                      : const Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 10),
              Semantics(
                image: true,
                label:
                    'Diagram vektor tiga fasa. Fasa R ${arusA.toStringAsFixed(1)} ampere, Fasa S ${arusB.toStringAsFixed(1)} ampere, Fasa T ${arusC.toStringAsFixed(1)} ampere, estimasi netral ${neutralCurrent.toStringAsFixed(1)} ampere.',
                child: SizedBox.square(
                  dimension: graphSize,
                  child: CustomPaint(
                    painter: _VectorPainter(
                      arusA: arusA,
                      arusB: arusB,
                      arusC: arusC,
                      isLight: isLight,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  SizedBox(
                    width: metricWidth,
                    child: _Metric(
                      label: 'Fasa R',
                      value: arusA,
                      color: const Color(0xFFEF4444),
                      isLight: isLight,
                    ),
                  ),
                  SizedBox(
                    width: metricWidth,
                    child: _Metric(
                      label: 'Fasa S',
                      value: arusB,
                      color: const Color(0xFFF59E0B),
                      isLight: isLight,
                    ),
                  ),
                  SizedBox(
                    width: metricWidth,
                    child: _Metric(
                      label: 'Fasa T',
                      value: arusC,
                      color: const Color(0xFFA8A29E),
                      isLight: isLight,
                    ),
                  ),
                  SizedBox(
                    width: metricWidth,
                    child: _Metric(
                      label: 'Netral*',
                      value: neutralCurrent,
                      color: const Color(0xFF0EA5E9),
                      isLight: isLight,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '*Estimasi arus netral teoretis akibat unbalance fasa.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 9,
                  fontStyle: FontStyle.italic,
                  color: isLight ? Colors.black45 : Colors.white38,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.color,
    required this.isLight,
  });

  final String label;
  final double value;
  final Color color;
  final bool isLight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isLight ? .09 : .13),
        border: Border.all(color: color.withValues(alpha: .22)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            child: Text(
              '${value.toStringAsFixed(1)}A',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: isLight ? const Color(0xFF1E293B) : Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VectorPainter extends CustomPainter {
  _VectorPainter({
    required this.arusA,
    required this.arusB,
    required this.arusC,
    required this.isLight,
  });

  final double arusA;
  final double arusB;
  final double arusC;
  final bool isLight;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * .37;
    final maxValue = math.max(1.0, math.max(arusA, math.max(arusB, arusC)));
    final scale = radius / maxValue;

    final guidePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = isLight
          ? Colors.black.withValues(alpha: .10)
          : Colors.white.withValues(alpha: .08);

    for (final factor in [.33, .66, 1.0]) {
      canvas.drawCircle(center, radius * factor, guidePaint);
    }

    const angles = [
      -math.pi / 2,
      210 * math.pi / 180,
      330 * math.pi / 180,
    ];
    for (final angle in angles) {
      canvas.drawLine(
        center,
        center + Offset(math.cos(angle), math.sin(angle)) * radius,
        guidePaint,
      );
    }

    void vector(double value, double angle, Color color, {bool dashed = false}) {
      if (value <= .01) return;
      final end = center +
          Offset(math.cos(angle), math.sin(angle)) * (value * scale);
      final paint = Paint()
        ..color = color
        ..strokeCap = StrokeCap.round
        ..strokeWidth = dashed ? 2.4 : 4;

      if (dashed) {
        final delta = end - center;
        final length = delta.distance;
        if (length > 0) {
          final unit = delta / length;
          double distance = 0;
          while (distance < length) {
            final start = center + unit * distance;
            final dashEnd = center +
                unit * math.min(distance + 7, length).toDouble();
            canvas.drawLine(start, dashEnd, paint);
            distance += 11;
          }
        }
      } else {
        canvas.drawLine(center, end, paint);
      }
      _drawArrow(canvas, end, angle, color, dashed ? 8 : 10);
    }

    vector(arusA, angles[0], const Color(0xFFEF4444));
    vector(arusB, angles[1], const Color(0xFFF59E0B));
    vector(
      arusC,
      angles[2],
      isLight ? const Color(0xFF4B5563) : const Color(0xFFA8A29E),
    );

    final ax = arusA * scale * math.cos(angles[0]);
    final ay = arusA * scale * math.sin(angles[0]);
    final bx = arusB * scale * math.cos(angles[1]);
    final by = arusB * scale * math.sin(angles[1]);
    final cx = arusC * scale * math.cos(angles[2]);
    final cy = arusC * scale * math.sin(angles[2]);
    final sum = Offset(ax + bx + cx, ay + by + cy);
    if (sum.distance > .6) {
      final end = center + sum;
      final angle = math.atan2(sum.dy, sum.dx);
      final neutralPaint = Paint()
        ..color = const Color(0xFF0EA5E9)
        ..strokeWidth = 2.3
        ..strokeCap = StrokeCap.round;
      final length = sum.distance;
      final unit = sum / length;
      double distance = 0;
      while (distance < length) {
        canvas.drawLine(
          center + unit * distance,
          center + unit * math.min(distance + 6, length).toDouble(),
          neutralPaint,
        );
        distance += 10;
      }
      _drawArrow(canvas, end, angle, const Color(0xFF0EA5E9), 8);
    }

    canvas.drawCircle(
      center,
      6,
      Paint()..color = isLight ? Colors.white : const Color(0xFF1E293B),
    );
    canvas.drawCircle(
      center,
      6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = isLight ? const Color(0xFF64748B) : Colors.white,
    );

    _label(
      canvas,
      'R / A',
      Offset(
        center.dx - 17,
        math.max(2.0, size.height * .05).toDouble(),
      ),
      const Color(0xFFEF4444),
    );
    _label(
      canvas,
      'S / B',
      Offset(
        math.max(2.0, size.width * .08).toDouble(),
        size.height - 30,
      ),
      const Color(0xFFF59E0B),
    );
    _label(
      canvas,
      'T / C',
      Offset(
        size.width - math.min(58.0, size.width * .24).toDouble(),
        size.height - 30,
      ),
      isLight ? const Color(0xFF475569) : const Color(0xFFD6D3D1),
    );
  }

  void _drawArrow(
    Canvas canvas,
    Offset end,
    double angle,
    Color color,
    double size,
  ) {
    final path = Path()
      ..moveTo(end.dx, end.dy)
      ..lineTo(
        end.dx - size * math.cos(angle - .5),
        end.dy - size * math.sin(angle - .5),
      )
      ..lineTo(
        end.dx - size * math.cos(angle + .5),
        end.dy - size * math.sin(angle + .5),
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _label(Canvas canvas, String text, Offset position, Color color) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, position);
  }

  @override
  bool shouldRepaint(covariant _VectorPainter oldDelegate) {
    return oldDelegate.arusA != arusA ||
        oldDelegate.arusB != arusB ||
        oldDelegate.arusC != arusC ||
        oldDelegate.isLight != isLight;
  }
}
