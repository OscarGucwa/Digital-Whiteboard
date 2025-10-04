import 'package:flutter/material.dart';
import 'package:flutter_drawing_board/paint_contents.dart';

/// A selection rectangle (marquee box)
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
    selectionRect = Rect.fromPoints(selectionRect!.topLeft, nowPoint);
  }

  @override
  void draw(Canvas canvas, Size size, bool deeper) {
    if (selectionRect != null) {
      final paint = Paint()
        ..color = Colors.blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawRect(selectionRect!, paint);
    }
  }

  @override
  SelectionContent copy() => SelectionContent();

  @override
  Map<String, dynamic> toContentJson() => {};
}
