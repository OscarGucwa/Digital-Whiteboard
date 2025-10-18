import 'package:flutter/material.dart';
import 'package:flutter_drawing_board/paint_contents.dart';

/// A simple selection rectangle (marquee box)
/// This content does not modify other drawings; it only draws a selection outline.
class SelectionContent extends PaintContent {
  SelectionContent();

  Rect? selectionRect;

  @override
  String get contentType => 'SelectionContent';

  @override
  void startDraw(Offset startPoint) {
    selectionRect = Rect.fromPoints(startPoint, startPoint);
  }

  @override
  void drawing(Offset nowPoint) {
    if (selectionRect == null) return;
    selectionRect = Rect.fromPoints(selectionRect!.topLeft, nowPoint);
  }

  @override
  void draw(Canvas canvas, Size size, bool deeper) {
    if (selectionRect == null) return;

    final paint = Paint()
      ..color = Colors.blueAccent.withOpacity(0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final fillPaint = Paint()
      ..color = Colors.blueAccent.withOpacity(0.15)
      ..style = PaintingStyle.fill;

    // Draw semi-transparent fill and outline
    canvas.drawRect(selectionRect!, fillPaint);
    canvas.drawRect(selectionRect!, paint);
  }

  @override
  SelectionContent copy() => SelectionContent();

  @override
  Map<String, dynamic> toContentJson() => {};
}
