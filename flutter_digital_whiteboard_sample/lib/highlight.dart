import 'package:flutter/painting.dart';
import 'package:flutter/material.dart';
import 'package:flutter_drawing_board/paint_contents.dart';
import 'package:flutter_drawing_board/paint_extension.dart';
import 'package:flutter_drawing_board/src/draw_path/draw_path.dart';

//basically like simple line but with standard highlight opacity
class Highlight extends PaintContent {
  Highlight();

  Highlight.data({
    required this.path,
    required Paint paint,
  }) : super.paint(paint);

  factory Highlight.fromJson(Map<String, dynamic> data) {
    return Highlight.data(
      path: DrawPath.fromJson(data['path'] as Map<String, dynamic>),
      paint: jsonToPaint(data['paint'] as Map<String, dynamic>),
    );
  }

  //standard opacity for highlights
  static final double opacity = 0.3;

  DrawPath path = DrawPath();

  @override
  String get contentType => 'Highlight';

  @override
  void startDraw(Offset startPoint){
    //same color as normal but with reduced opacity
    paint.color = paint.color.withValues(alpha: opacity);
    path.moveTo(startPoint.dx, startPoint.dy);
  }

  @override
  void drawing(Offset nowPoint) => path.lineTo(nowPoint.dx, nowPoint.dy);

  @override
  void draw(Canvas canvas, Size size, bool deeper) =>
      canvas.drawPath(path.path, paint);

  @override
  Highlight copy() => Highlight();

  @override
  Map<String, dynamic> toContentJson() {
    return <String, dynamic>{
      'path': path.toJson(),
      'paint': paint.toJson(),
    };
  }
}
