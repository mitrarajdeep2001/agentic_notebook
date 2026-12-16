import 'package:flutter/material.dart';

class TemplatePainter extends CustomPainter {
  final String templateId;
  final bool isThumbnail;
  final Color backgroundColor;

  const TemplatePainter({
    required this.templateId,
    this.isThumbnail = false,
    this.backgroundColor = Colors.white,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = backgroundColor;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final linePaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = isThumbnail ? 0.8 : 1.0;

    final accentPaint = Paint()
      ..color = const Color(0xFFC7D2FE)
      ..strokeWidth = isThumbnail ? 1.0 : 1.4
      ..style = PaintingStyle.stroke;

    final dotPaint = Paint()..color = const Color(0xFFCBD5E1);

    final step = isThumbnail ? 12.0 : 28.0;

    switch (templateId) {
      case 'blank':
        break;
      case 'dotted':
        for (double x = step; x < size.width - 6; x += step) {
          for (double y = step; y < size.height - 6; y += step) {
            canvas.drawCircle(Offset(x, y), isThumbnail ? 0.9 : 1.4, dotPaint);
          }
        }
        break;
      case 'lined':
        for (double y = step * 1.4; y < size.height - 8; y += step) {
          canvas.drawLine(Offset(14, y), Offset(size.width - 14, y), linePaint);
        }
        break;
      case 'grid':
        for (double x = step; x < size.width - 6; x += step) {
          canvas.drawLine(Offset(x, 8), Offset(x, size.height - 8), linePaint);
        }
        for (double y = step; y < size.height - 6; y += step) {
          canvas.drawLine(Offset(8, y), Offset(size.width - 8, y), linePaint);
        }
        break;
      case 'cornell_notes':
        final cueX = size.width * 0.28;
        final sumY = size.height * 0.80;
        for (double y = step * 1.4; y < sumY - 6; y += step) {
          canvas.drawLine(Offset(12, y), Offset(size.width - 12, y), linePaint);
        }
        canvas.drawLine(
          Offset(cueX, 12),
          Offset(cueX, sumY),
          Paint()
            ..color = const Color(0xFFFCA5A5)
            ..strokeWidth = isThumbnail ? 1.2 : 1.8,
        );
        canvas.drawLine(
          Offset(12, sumY),
          Offset(size.width - 12, sumY),
          Paint()
            ..color = const Color(0xFF93C5FD)
            ..strokeWidth = isThumbnail ? 1.2 : 1.8,
        );
        break;
      case 'daily_planner':
        final splitX = size.width * 0.56;
        canvas.drawRect(
          Rect.fromLTWH(12, 12, splitX - 18, size.height - 24),
          accentPaint,
        );
        canvas.drawRect(
          Rect.fromLTWH(splitX, 12, size.width - splitX - 12, (size.height - 30) * 0.48),
          accentPaint,
        );
        canvas.drawRect(
          Rect.fromLTWH(splitX, 18 + (size.height - 30) * 0.48, size.width - splitX - 12, (size.height - 30) * 0.50),
          accentPaint,
        );
        for (double y = 32; y < size.height - 20; y += step) {
          canvas.drawLine(Offset(18, y), Offset(splitX - 12, y), linePaint);
        }
        break;
      case 'weekly_planner':
        final cols = 4;
        final rows = 2;
        final pad = isThumbnail ? 6.0 : 16.0;
        final cellW = (size.width - pad * (cols + 1)) / cols;
        final cellH = (size.height - pad * (rows + 1)) / rows;
        for (int r = 0; r < rows; r++) {
          for (int c = 0; c < cols; c++) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(pad + c * (cellW + pad), pad + r * (cellH + pad), cellW, cellH),
                Radius.circular(isThumbnail ? 3 : 8),
              ),
              accentPaint,
            );
          }
        }
        break;
      case 'monthly_planner':
        final pad = isThumbnail ? 6.0 : 16.0;
        final topH = size.height * 0.14;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(pad, pad, size.width - pad * 2, topH),
            Radius.circular(isThumbnail ? 3 : 8),
          ),
          accentPaint,
        );
        final gridTop = pad * 2 + topH;
        final cols = 7;
        final rows = 4;
        final cellW = (size.width - pad * 2) / cols;
        final cellH = (size.height - gridTop - pad) / rows;
        for (int c = 0; c <= cols; c++) {
          final x = pad + c * cellW;
          canvas.drawLine(Offset(x, gridTop), Offset(x, size.height - pad), linePaint);
        }
        for (int r = 0; r <= rows; r++) {
          final y = gridTop + r * cellH;
          canvas.drawLine(Offset(pad, y), Offset(size.width - pad, y), linePaint);
        }
        break;
      case 'content_planner':
      case 'project_plan':
        final pad = isThumbnail ? 6.0 : 18.0;
        final cols = 3;
        final colW = (size.width - pad * (cols + 1)) / cols;
        for (int c = 0; c < cols; c++) {
          final x = pad + c * (colW + pad);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x, pad, colW, size.height - pad * 2),
              Radius.circular(isThumbnail ? 4 : 10),
            ),
            accentPaint,
          );
          canvas.drawLine(
            Offset(x, pad + (isThumbnail ? 12 : 34)),
            Offset(x + colW, pad + (isThumbnail ? 12 : 34)),
            linePaint,
          );
        }
        break;
      case 'brainstorm':
        final cx = size.width / 2;
        final cy = size.height / 2;
        final r = isThumbnail ? 12.0 : 42.0;
        final offsets = [
          Offset(cx - size.width * 0.28, cy - size.height * 0.26),
          Offset(cx + size.width * 0.28, cy - size.height * 0.26),
          Offset(cx - size.width * 0.28, cy + size.height * 0.26),
          Offset(cx + size.width * 0.28, cy + size.height * 0.26),
        ];
        for (final o in offsets) {
          canvas.drawLine(Offset(cx, cy), o, accentPaint);
          canvas.drawCircle(o, r * 0.65, accentPaint);
        }
        canvas.drawCircle(
          Offset(cx, cy),
          r,
          Paint()..color = const Color(0xFFEEF2FF),
        );
        canvas.drawCircle(Offset(cx, cy), r, accentPaint);
        break;
      case 'idea_journal':
        final pad = isThumbnail ? 6.0 : 18.0;
        final w = (size.width - pad * 3) / 2;
        final h = (size.height - pad * 3) / 2;
        for (int r = 0; r < 2; r++) {
          for (int c = 0; c < 2; c++) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(pad + c * (w + pad), pad + r * (h + pad), w, h),
                Radius.circular(isThumbnail ? 4 : 10),
              ),
              accentPaint,
            );
          }
        }
        break;
      case 'study_notes':
      case 'research':
      case 'technical_notes':
      default:
        final pad = isThumbnail ? 6.0 : 18.0;
        final headerH = isThumbnail ? 14.0 : 48.0;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(pad, pad, size.width - pad * 2, headerH),
            Radius.circular(isThumbnail ? 3 : 8),
          ),
          Paint()..color = const Color(0xFFF5F3FF),
        );
        for (double y = pad + headerH + step; y < size.height - pad * 3; y += step) {
          canvas.drawLine(Offset(pad, y), Offset(size.width - pad, y), linePaint);
        }
        break;
    }
  }

  @override
  bool shouldRepaint(covariant TemplatePainter oldDelegate) =>
      oldDelegate.templateId != templateId ||
      oldDelegate.isThumbnail != isThumbnail ||
      oldDelegate.backgroundColor != backgroundColor;
}
