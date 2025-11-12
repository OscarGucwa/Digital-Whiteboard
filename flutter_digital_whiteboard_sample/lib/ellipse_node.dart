import 'package:flutter/material.dart';
import 'package:flutter_drawing_board/paint_contents.dart';
import 'package:flutter_digital_whiteboard/connectable.dart';
import 'package:flutter/painting.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter_drawing_board/paint_extension.dart';

class EllipseNode extends PaintContent implements Connectable {
  EllipseNode({required this.id});

  EllipseNode.data({
    required this.id,
    required this.startPoint,
    required this.endPoint,
    required Paint paint,
  }) : super.paint(paint);

  factory EllipseNode.fromJson(Map<String, dynamic> data) => EllipseNode.data(
        id: data['id'] as String,
        startPoint: jsonToOffset(data['startPoint']),
        endPoint: jsonToOffset(data['endPoint']),
        paint: jsonToPaint(data['paint']),
      );

  late Offset startPoint;
  late Offset endPoint;
  final String id;
  
  Rect get rect => Rect.fromPoints(startPoint, endPoint);

  // ---- Connectable anchors (cardinal points) ----
  @override
  List<Offset> getAnchorPoints() {
    final r = rect;
    final c = r.center;
    return [
      Offset(r.left,  c.dy), // W
      Offset(r.right, c.dy), // E
      Offset(c.dx,    r.top), // N
      Offset(c.dx,    r.bottom), // S
    ];
  }

  @override
  String get contentType => 'EllipseNode';

  @override
  void startDraw(Offset p) {
    startPoint = endPoint = p;
    // Register so arrows can snap
    Connectables.I.register(id, this);
  }

  @override
  void drawing(Offset now) {
    endPoint = now;
  }

  @override
  void endDraw() {
    // no-op
  }

  @override
  void draw(Canvas canvas, Size size, bool isErasing) {
    final r = rect;
    final p = (paint..style = PaintingStyle.stroke);
    canvas.drawOval(r, p);
  }

  @override
  EllipseNode copy() => EllipseNode(id: const Uuid().v4())..paint = paint;

  @override
  Map<String, dynamic> toContentJson() => {
        'id': id,
        'startPoint': startPoint.toJson(),
        'endPoint': endPoint.toJson(),
        'paint': paint.toJson(),
  };

  @override
  Offset closestAnchor(Offset p) {
    final a = getAnchorPoints();
    a.sort((x, y) => (x - p).distance.compareTo((y - p).distance));
    return a.first;
  }
}