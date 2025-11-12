import 'package:flutter/material.dart';
import 'package:flutter_drawing_board/flutter_drawing_board.dart';
import 'package:flutter_drawing_board/paint_contents.dart';
import 'package:flutter_digital_whiteboard/connectable.dart';
import 'package:flutter/painting.dart';
import 'package:uuid/uuid.dart';
//import 'package:flutter_drawing_board/src/paint_extension/ex_paint.dart';
//import 'package:flutter_drawing_board/src/paint_extension/ex_offset.dart';
import 'package:flutter_drawing_board/paint_extension.dart';
import 'dart:math' as math;

class ArrowLine extends PaintContent {
  final String id;
  String? fromId;
  String? toId;

  late Offset startPoint;
  late Offset endPoint;

  // You can tweak this; set to null to always snap to the nearest anchor
  final double snapMaxDistance;

  ArrowLine({
    required this.id,
    this.fromId,
    this.toId,
    this.snapMaxDistance = 24.0, // pixels
  });

  ArrowLine.data({
    required this.id,
    required this.startPoint,
    required this.endPoint,
    required Paint paint,
    this.fromId,
    this.toId,
    this.snapMaxDistance = 24.0,
  }) : super.paint(paint);

  factory ArrowLine.fromJson(Map<String, dynamic> data) => ArrowLine.data(
        id: data['id'] as String,
        startPoint: jsonToOffset(data['startPoint']),
        endPoint: jsonToOffset(data['endPoint']),
        paint: jsonToPaint(data['paint']),
        fromId: data['fromId'] as String?,
        toId: data['toId'] as String?,
        snapMaxDistance: (data['snapMaxDistance'] as num?)?.toDouble() ?? 24.0,
      );

  @override
  String get contentType => 'ArrowLine';

  @override
  void startDraw(Offset p) {
    // Choose a starting shape (nearest anchor to pointer)
    final hit = Connectables.I.nearestAnchor(p);
    if (hit != null && (snapMaxDistance == 0 || hit.distance <= snapMaxDistance)) {
      fromId = hit.id;
      startPoint = hit.anchor;
    } else {
      startPoint = p; // free start
    }
    endPoint = p;
  }

  @override
  void drawing(Offset now) {
    // Choose current target shape (exclude the origin to avoid self-snap)
    final hit = Connectables.I.nearestAnchor(now, excludeId: fromId);
    if (hit != null && (snapMaxDistance == 0 || hit.distance <= snapMaxDistance)) {
      toId = hit.id;
      endPoint = hit.anchor;
    } else {
      toId = null;
      endPoint = now; // free end while moving
    }
  }

  @override
  void endDraw() {
    // Optional: If the endpoint didn’t snap, you can keep it free or cancel.
    // If you want to force connections, you could discard arrows with null ends here.
  }

  @override
  void draw(Canvas canvas, Size size, bool isErasing) {
    final p = (paint..style = PaintingStyle.stroke);
    canvas.drawLine(startPoint, endPoint, p);
    _drawArrowHead(canvas, p, startPoint, endPoint);
  }

  void _drawArrowHead(Canvas c, Paint p, Offset a, Offset b) {
    final v = b - a;
    if (v.distance < 1) return;
    final ang = math.atan2(v.dy, v.dx);
    const L = 12.0;
    const spread = 25 * math.pi / 180;
    final p1 = b - Offset(L * math.cos(ang - spread), L * math.sin(ang - spread));
    final p2 = b - Offset(L * math.cos(ang + spread), L * math.sin(ang + spread));
    final path = Path()..moveTo(b.dx, b.dy)..lineTo(p1.dx, p1.dy)..lineTo(p2.dx, p2.dy)..close();
    c.drawPath(path, Paint()..color = p.color..style = PaintingStyle.fill);
  }

  @override
  ArrowLine copy() => ArrowLine(
        id: const Uuid().v4(),
        fromId: fromId,
        toId: toId,
        snapMaxDistance: snapMaxDistance,
      )..paint = paint;

  @override
  Map<String, dynamic> toContentJson() => {
        'id': id,
        'startPoint': startPoint.toJson(),
        'endPoint': endPoint.toJson(),
        'paint': paint.toJson(),
        'fromId': fromId,
        'toId': toId,
        'snapMaxDistance': snapMaxDistance,
      };
}
