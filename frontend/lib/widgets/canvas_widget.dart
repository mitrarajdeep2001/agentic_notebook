import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';
import 'template_painter.dart';

enum CanvasTool {
  select,
  pen,
  highlighter,
  text,
  sticky,
  shape,
  arrow,
  table,
  code,
  equation,
  link,
}

class NotebookCanvasWidget extends StatefulWidget {
  final PageModel page;
  final CanvasTool activeTool;
  final Color activeColor;
  final double activeStrokeWidth;
  final String? selectedElementId;
  final ValueChanged<String?> onSelectElement;
  final ValueChanged<List<CanvasElementModel>> onElementsChanged;
  final Future<void> Function(CanvasElementModel el)? onEditElement;
  final Offset? aiCursorPosition;
  final bool readOnly;

  const NotebookCanvasWidget({
    super.key,
    required this.page,
    required this.activeTool,
    required this.activeColor,
    required this.activeStrokeWidth,
    required this.selectedElementId,
    required this.onSelectElement,
    required this.onElementsChanged,
    this.onEditElement,
    this.aiCursorPosition,
    this.readOnly = false,
  });

  @override
  State<NotebookCanvasWidget> createState() => _NotebookCanvasWidgetState();
}

class _NotebookCanvasWidgetState extends State<NotebookCanvasWidget> {
  static const double canvasWidth = 900;
  static const double canvasHeight = 640;

  List<Map<String, double>> _activeStrokePoints = [];

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

  void _startDrawing(Offset pos) {
    if (widget.readOnly) return;
    if (widget.activeTool == CanvasTool.pen || widget.activeTool == CanvasTool.highlighter) {
      setState(() {
        _activeStrokePoints = [
          {'x': pos.dx, 'y': pos.dy}
        ];
      });
    } else if (widget.activeTool == CanvasTool.select) {
      widget.onSelectElement(null);
    } else {
      _placeNewElementAt(pos);
    }
  }

  void _updateDrawing(Offset pos) {
    if (widget.readOnly) return;
    if (widget.activeTool == CanvasTool.pen || widget.activeTool == CanvasTool.highlighter) {
      setState(() {
        _activeStrokePoints.add({'x': pos.dx, 'y': pos.dy});
      });
    }
  }

  void _endDrawing() {
    if (widget.readOnly) return;
    if ((widget.activeTool == CanvasTool.pen || widget.activeTool == CanvasTool.highlighter) &&
        _activeStrokePoints.length >= 2) {
      final isHl = widget.activeTool == CanvasTool.highlighter;
      final el = CanvasElementModel(
        id: _newId(),
        type: isHl ? 'highlighter' : 'stroke',
        color: colorToHex(widget.activeColor),
        strokeWidth: isHl ? 14.0 : widget.activeStrokeWidth,
        points: List.from(_activeStrokePoints),
        zIndex: widget.page.elements.length + 1,
      );
      final updated = [...widget.page.elements, el];
      setState(() => _activeStrokePoints = []);
      widget.onElementsChanged(updated);
    } else {
      setState(() => _activeStrokePoints = []);
    }
  }

  void _placeNewElementAt(Offset pos) {
    final x = pos.dx.clamp(16.0, canvasWidth - 220.0);
    final y = pos.dy.clamp(16.0, canvasHeight - 130.0);
    final hex = colorToHex(widget.activeColor);
    late CanvasElementModel el;

    switch (widget.activeTool) {
      case CanvasTool.text:
        el = CanvasElementModel(
          id: _newId(),
          type: 'text',
          x: x,
          y: y,
          width: 240,
          height: 52,
          color: hex,
          text: 'Double-click to edit note',
          fontStyle: 'handwritten',
          fontSize: 22,
          zIndex: widget.page.elements.length + 1,
        );
        break;
      case CanvasTool.sticky:
        el = CanvasElementModel(
          id: _newId(),
          type: 'sticky',
          x: x,
          y: y,
          width: 200,
          height: 130,
          color: '#78350F',
          fillColor: '#FEF08A',
          text: 'Sticky note ✏️\nWrite a quick reminder...',
          fontStyle: 'handwritten',
          fontSize: 16,
          zIndex: widget.page.elements.length + 1,
        );
        break;
      case CanvasTool.shape:
        el = CanvasElementModel(
          id: _newId(),
          type: 'shape',
          x: x,
          y: y,
          width: 180,
          height: 84,
          shapeKind: 'rounded',
          color: hex,
          fillColor: '#EEF2FF',
          text: 'Concept Block',
          fontSize: 13.5,
          zIndex: widget.page.elements.length + 1,
        );
        break;
      case CanvasTool.arrow:
        el = CanvasElementModel(
          id: _newId(),
          type: 'arrow',
          x: x,
          y: y,
          width: 110,
          height: 24,
          color: hex,
          points: [
            {'x': x, 'y': y + 12},
            {'x': x + 110, 'y': y + 12},
          ],
          zIndex: widget.page.elements.length + 1,
        );
        break;
      case CanvasTool.table:
        el = CanvasElementModel(
          id: _newId(),
          type: 'table',
          x: x,
          y: y,
          width: 340,
          height: 135,
          color: '#334155',
          fillColor: '#F8FAFC',
          rows: const [
            ['Topic', 'Owner', 'Status'],
            ['Research', 'Agent', 'Done'],
            ['Draft', 'You', 'In Progress'],
          ],
          zIndex: widget.page.elements.length + 1,
        );
        break;
      case CanvasTool.code:
        el = CanvasElementModel(
          id: _newId(),
          type: 'code',
          x: x,
          y: y,
          width: 340,
          height: 120,
          language: 'python',
          text: 'def summarize(notes):\n    return f"{len(notes)} insights ready"',
          zIndex: widget.page.elements.length + 1,
        );
        break;
      case CanvasTool.equation:
        el = CanvasElementModel(
          id: _newId(),
          type: 'equation',
          x: x,
          y: y,
          width: 280,
          height: 62,
          color: '#312E81',
          fillColor: '#EEF2FF',
          text: 'E = mc²  ·  ∫ f(x) dx',
          latex: r'E = mc^2',
          zIndex: widget.page.elements.length + 1,
        );
        break;
      case CanvasTool.link:
        el = CanvasElementModel(
          id: _newId(),
          type: 'link',
          x: x,
          y: y,
          width: 250,
          height: 88,
          color: '#0F172A',
          fillColor: '#F8FAFC',
          text: 'Agentic Notebook Reference',
          url: 'https://ai-gentic-notebook-yt.vercel.app',
          meta: const {'snippet': 'Pinned web resource'},
          zIndex: widget.page.elements.length + 1,
        );
        break;
      default:
        return;
    }

    final updated = [...widget.page.elements, el];
    widget.onElementsChanged(updated);
    widget.onSelectElement(el.id);
  }

  void _moveElement(CanvasElementModel target, Offset delta) {
    final updated = widget.page.elements.map((el) {
      if (el.id != target.id) return el;
      final copy = el.copy();
      copy.x = (copy.x + delta.dx).clamp(0.0, canvasWidth - 40);
      copy.y = (copy.y + delta.dy).clamp(0.0, canvasHeight - 30);
      if (copy.type == 'arrow' && copy.points.length >= 2) {
        copy.points = copy.points
            .map((p) => {'x': (p['x'] ?? 0) + delta.dx, 'y': (p['y'] ?? 0) + delta.dy})
            .toList();
      }
      return copy;
    }).toList();
    widget.onElementsChanged(updated);
  }

  void _resizeElement(CanvasElementModel target, Offset delta) {
    final updated = widget.page.elements.map((el) {
      if (el.id != target.id) return el;
      final copy = el.copy();
      copy.width = math.max(80, copy.width + delta.dx);
      copy.height = math.max(36, copy.height + delta.dy);
      return copy;
    }).toList();
    widget.onElementsChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final sorted = [...widget.page.elements]..sort((a, b) => a.zIndex.compareTo(b.zIndex));

    return Container(
      width: canvasWidth,
      height: canvasHeight,
      decoration: BoxDecoration(
        color: parseHexColor(widget.page.backgroundColor, Colors.white),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (d) => _startDrawing(d.localPosition),
          onPanUpdate: (d) => _updateDrawing(d.localPosition),
          onPanEnd: (_) => _endDrawing(),
          onTapDown: (d) {
            if (widget.activeTool == CanvasTool.select) {
              widget.onSelectElement(null);
            } else if (widget.activeTool != CanvasTool.pen &&
                widget.activeTool != CanvasTool.highlighter) {
              _placeNewElementAt(d.localPosition);
            }
          },
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: TemplatePainter(
                    templateId: widget.page.template,
                    backgroundColor: parseHexColor(widget.page.backgroundColor, Colors.white),
                  ),
                ),
              ),
              Positioned.fill(
                child: CustomPaint(
                  painter: _VectorStrokesPainter(
                    elements: sorted,
                    livePoints: _activeStrokePoints,
                    liveColor: widget.activeColor,
                    liveWidth: widget.activeTool == CanvasTool.highlighter
                        ? 14.0
                        : widget.activeStrokeWidth,
                    liveIsHighlighter: widget.activeTool == CanvasTool.highlighter,
                  ),
                ),
              ),
              for (final el in sorted)
                if (el.type != 'stroke' && el.type != 'highlighter' && el.type != 'arrow')
                  _buildPositionedElement(el),
              if (widget.aiCursorPosition != null)
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 340),
                  curve: Curves.easeOutCubic,
                  left: widget.aiCursorPosition!.dx,
                  top: widget.aiCursorPosition!.dy,
                  child: IgnorePointer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: const BoxDecoration(
                            gradient: AppColors.brandGradient,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.auto_awesome, color: Colors.white, size: 14),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            gradient: AppColors.brandGradient,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.violet.withValues(alpha: 0.35),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: const Text(
                            'AI Agent',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPositionedElement(CanvasElementModel el) {
    final isSelected = widget.selectedElementId == el.id;

    return Positioned(
      left: el.x,
      top: el.y,
      width: el.width,
      height: el.height,
      child: GestureDetector(
        onTap: widget.readOnly ? null : () => widget.onSelectElement(el.id),
        onDoubleTap: widget.readOnly || widget.onEditElement == null
            ? null
            : () => widget.onEditElement!(el),
        onPanUpdate: widget.readOnly ? null : (d) => _moveElement(el, d.delta),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(child: _renderElementBody(el)),
            if (isSelected && !widget.readOnly)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.violet, width: 1.6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            if (isSelected && !widget.readOnly)
              Positioned(
                right: -6,
                bottom: -6,
                child: GestureDetector(
                  onPanUpdate: (d) => _resizeElement(el, d.delta),
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: AppColors.violet, width: 2),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _renderElementBody(CanvasElementModel el) {
    final fg = parseHexColor(el.color, AppColors.ink);
    final bg = parseHexColor(el.fillColor, const Color(0xFFFEF08A));

    switch (el.type) {
      case 'sticky':
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: fg.withValues(alpha: 0.18)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(2, 4),
              ),
            ],
          ),
          child: Text(
            el.text,
            style: el.fontStyle == 'handwritten'
                ? AppTheme.handwritten(size: el.fontSize + 2, color: fg, weight: FontWeight.w600)
                : TextStyle(fontSize: el.fontSize, color: fg, height: 1.35),
          ),
        );

      case 'shape':
        final isCircle = el.shapeKind == 'circle';
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: bg,
            shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: isCircle ? null : BorderRadius.circular(el.shapeKind == 'rect' ? 4 : 12),
            border: Border.all(color: fg, width: el.strokeWidth),
          ),
          alignment: Alignment.center,
          child: Text(
            el.text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: el.fontSize,
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
        );

      case 'code':
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF334155)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  el.language.toUpperCase(),
                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: SingleChildScrollView(
                  child: Text(el.text, style: AppTheme.mono(size: 12)),
                ),
              ),
            ],
          ),
        );

      case 'equation':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: fg.withValues(alpha: 0.35)),
          ),
          alignment: Alignment.center,
          child: Text(
            el.text.isNotEmpty ? el.text : el.latex,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: fg,
              letterSpacing: 0.4,
            ),
          ),
        );

      case 'link':
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.language_rounded, size: 15, color: AppColors.indigo),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      el.text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                el.meta['snippet']?.toString() ?? el.url,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
              const Spacer(),
              Text(
                el.url,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10.5, color: AppColors.indigo),
              ),
            ],
          ),
        );

      case 'table':
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (int r = 0; r < el.rows.length; r++)
                Expanded(
                  child: Container(
                    color: r == 0 ? const Color(0xFFF1F5F9) : Colors.white,
                    child: Row(
                      children: [
                        for (final cell in el.rows[r])
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              decoration: const BoxDecoration(
                                border: Border(
                                  right: BorderSide(color: AppColors.borderLight),
                                  bottom: BorderSide(color: AppColors.borderLight),
                                ),
                              ),
                              alignment: Alignment.centerLeft,
                              child: Text(
                                cell,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: r == 0 ? FontWeight.w700 : FontWeight.w400,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );

      case 'image':
        final b64 = el.meta['base64']?.toString() ?? '';
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: b64.isNotEmpty
              ? Image.memory(base64Decode(b64), fit: BoxFit.cover)
              : const Center(child: Icon(Icons.image_outlined, color: AppColors.muted, size: 32)),
        );

      case 'text':
      default:
        final style = el.fontStyle == 'handwritten'
            ? AppTheme.handwritten(size: el.fontSize, color: fg)
            : el.fontStyle == 'mono'
                ? AppTheme.mono(size: el.fontSize, color: fg)
                : TextStyle(fontSize: el.fontSize, color: fg, height: 1.4, fontWeight: FontWeight.w500);
        return Align(
          alignment: Alignment.topLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: el.highlighted
                ? BoxDecoration(
                    color: parseHexColor(el.highlightColor, const Color(0xFFFEF08A)),
                    borderRadius: BorderRadius.circular(6),
                  )
                : null,
            child: Text(el.text, style: style),
          ),
        );
    }
  }
}

class _VectorStrokesPainter extends CustomPainter {
  final List<CanvasElementModel> elements;
  final List<Map<String, double>> livePoints;
  final Color liveColor;
  final double liveWidth;
  final bool liveIsHighlighter;

  const _VectorStrokesPainter({
    required this.elements,
    required this.livePoints,
    required this.liveColor,
    required this.liveWidth,
    required this.liveIsHighlighter,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final el in elements) {
      if (el.type == 'stroke' || el.type == 'highlighter') {
        _drawFreehand(
          canvas,
          el.points,
          parseHexColor(el.color, AppColors.ink),
          el.strokeWidth,
          el.type == 'highlighter',
        );
      } else if (el.type == 'arrow') {
        _drawArrow(canvas, el);
      }
    }

    if (livePoints.length >= 2) {
      _drawFreehand(canvas, livePoints, liveColor, liveWidth, liveIsHighlighter);
    }
  }

  void _drawFreehand(
    Canvas canvas,
    List<Map<String, double>> pts,
    Color color,
    double strokeWidth,
    bool isHl,
  ) {
    if (pts.length < 2) return;
    final paint = Paint()
      ..color = isHl ? color.withValues(alpha: 0.35) : color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final path = Path()..moveTo(pts.first['x'] ?? 0, pts.first['y'] ?? 0);
    for (int i = 1; i < pts.length; i++) {
      path.lineTo(pts[i]['x'] ?? 0, pts[i]['y'] ?? 0);
    }
    canvas.drawPath(path, paint);
  }

  void _drawArrow(Canvas canvas, CanvasElementModel el) {
    final pts = el.points.length >= 2
        ? el.points
        : [
            {'x': el.x, 'y': el.y + el.height / 2},
            {'x': el.x + el.width, 'y': el.y + el.height / 2},
          ];
    final p1 = Offset(pts.first['x'] ?? el.x, pts.first['y'] ?? el.y);
    final p2 = Offset(pts.last['x'] ?? el.x + 50, pts.last['y'] ?? el.y);

    final paint = Paint()
      ..color = parseHexColor(el.color, AppColors.indigo)
      ..strokeWidth = el.strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(p1, p2, paint);

    final angle = math.atan2(p2.dy - p1.dy, p2.dx - p1.dx);
    const arrowLen = 10.0;
    const arrowAngle = 0.52;
    final a1 = Offset(
      p2.dx - arrowLen * math.cos(angle - arrowAngle),
      p2.dy - arrowLen * math.sin(angle - arrowAngle),
    );
    final a2 = Offset(
      p2.dx - arrowLen * math.cos(angle + arrowAngle),
      p2.dy - arrowLen * math.sin(angle + arrowAngle),
    );
    canvas.drawLine(p2, a1, paint);
    canvas.drawLine(p2, a2, paint);
  }

  @override
  bool shouldRepaint(covariant _VectorStrokesPainter oldDelegate) => true;
}
