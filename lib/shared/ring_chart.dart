import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../core/constants.dart';

class RingSegment {
  final double value;
  final Color color;
  final String label;
  const RingSegment(this.value, this.color, this.label);
}

/// Signature animated donut chart (spec 2.4). Animates 600ms ease-in-out on
/// load. Shows an empty dotted ring with a CTA when there is no data.
class RingChart extends StatefulWidget {
  final List<RingSegment> segments;
  final Widget center;
  final double size;
  final String? emptyCta;
  final VoidCallback? onEmptyTap;
  final void Function(int index)? onSegmentTap;

  const RingChart({
    super.key,
    required this.segments,
    required this.center,
    this.size = 220,
    this.emptyCta,
    this.onEmptyTap,
    this.onSegmentTap,
  });

  @override
  State<RingChart> createState() => _RingChartState();
}

class _RingChartState extends State<RingChart> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: AppDurations.ring)..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  bool get _isEmpty =>
      widget.segments.isEmpty || widget.segments.every((s) => s.value <= 0);

  @override
  Widget build(BuildContext context) {
    final ringWidth = widget.size * 0.13;
    if (_isEmpty) {
      return _EmptyRing(
        size: widget.size,
        ringWidth: ringWidth,
        center: widget.center,
        cta: widget.emptyCta,
        onTap: widget.onEmptyTap,
      );
    }

    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_c.value);
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  startDegreeOffset: -90,
                  sectionsSpace: 2,
                  centerSpaceRadius: widget.size / 2 - ringWidth,
                  pieTouchData: PieTouchData(
                    touchCallback: (event, resp) {
                      if (event is FlTapUpEvent &&
                          resp?.touchedSection != null &&
                          widget.onSegmentTap != null) {
                        widget.onSegmentTap!(
                            resp!.touchedSection!.touchedSectionIndex);
                      }
                    },
                  ),
                  sections: [
                    for (final s in widget.segments)
                      PieChartSectionData(
                        value: s.value * t,
                        color: s.color,
                        radius: ringWidth,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
              widget.center,
            ],
          ),
        );
      },
    );
  }
}

class _EmptyRing extends StatelessWidget {
  final double size;
  final double ringWidth;
  final Widget center;
  final String? cta;
  final VoidCallback? onTap;
  const _EmptyRing({
    required this.size,
    required this.ringWidth,
    required this.center,
    this.cta,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size(size, size),
              painter: _DottedRingPainter(ringWidth: ringWidth),
            ),
            if (cta != null)
              Padding(
                padding: EdgeInsets.all(size * 0.18),
                child: Text(
                  cta!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            else
              center,
          ],
        ),
      ),
    );
  }
}

class _DottedRingPainter extends CustomPainter {
  final double ringWidth;
  _DottedRingPainter({required this.ringWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - ringWidth / 2;
    final paint = Paint()
      ..color = AppColors.surface2
      ..style = PaintingStyle.stroke
      ..strokeWidth = ringWidth
      ..strokeCap = StrokeCap.round;
    const dashCount = 40;
    const sweep = 6.2831853 / dashCount;
    for (var i = 0; i < dashCount; i++) {
      final start = i * sweep;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep * 0.55,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DottedRingPainter oldDelegate) => false;
}
