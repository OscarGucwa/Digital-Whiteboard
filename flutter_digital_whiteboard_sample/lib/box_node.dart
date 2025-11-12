import 'package:flutter/material.dart';
import 'package:flutter_drawing_board/paint_contents.dart';
import 'package:flutter_digital_whiteboard/connectable.dart';
import 'package:flutter/painting.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter_drawing_board/paint_extension.dart';

class BoxNode extends PaintContent implements Connectable {
  BoxNode({required this.id});

  BoxNode.data({
    required this.startPoint,
    required this.endPoint,
    required Paint paint,
    required this.id,
  }) : super.paint(paint);

  factory BoxNode.fromJson(Map<String, dynamic> data) {
    return BoxNode.data(
      startPoint: jsonToOffset(data['startPoint'] as Map<String, dynamic>),
      endPoint:   jsonToOffset(data['endPoint'] as Map<String, dynamic>),
      paint:      jsonToPaint(data['paint'] as Map<String, dynamic>),
      id:         data['id'] as String,
    );
  }

  late Offset startPoint;
  late Offset endPoint;
  final String id;

  Rect get rect => Rect.fromPoints(startPoint, endPoint); // no normalize()

  // ---- Connectable ----
  @override
  List<Offset> getAnchorPoints() {
    final r = rect;
    final c = r.center;
    return [
      Offset(r.left, c.dy),   // mid-left
      Offset(r.right, c.dy),  // mid-right
      Offset(c.dx, r.top),    // mid-top
      Offset(c.dx, r.bottom), // mid-bottom
    ];
  }

  // ---- PaintContent overrides ----
  @override
  String get contentType => 'BoxNode'; // required by flutter_drawing_board

  @override
  void startDraw(Offset p) {
    startPoint = p;
    endPoint = p;
    // (Optional) register with your Connectables registry here.
    Connectables.I.register(id, this);
  }

  @override
  void drawing(Offset now) {
    endPoint = now;
  }

  //@override
  // void endDraw() {
  //   // noop, or finalize
  // }

  @override
  void draw(Canvas canvas, Size size, bool isErasing) {
    final r = rect;
    final p = (paint..style = PaintingStyle.stroke);
    canvas.drawRect(r, p);
  }

  @override
  BoxNode copy() => BoxNode(id: const Uuid().v4());

  @override
  Map<String, dynamic> toContentJson() => {
        'startPoint': startPoint.toJson(),
        'endPoint': endPoint.toJson(),
        'paint': paint.toJson(),
        'id': id,
  };
  
  @override
  Offset closestAnchor(Offset p) {
    final a = getAnchorPoints();
    a.sort((x, y) => (x - p).distance.compareTo((y - p).distance));
    return a.first;
  }
}
