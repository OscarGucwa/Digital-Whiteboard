import 'package:flutter/material.dart';
import 'package:flutter_drawing_board/paint_contents.dart';
import 'package:flutter_drawing_board/paint_extension.dart';
import 'dart:math';
import 'connectable.dart';

class Ellipse extends PaintContent implements Connectable {
  Ellipse();

  Ellipse.data({
    required this.startPoint,
    required this.endPoint,
    required this.A,
    required this.B,
    required this.C,
    required this.D,
    required Paint paint,
  }) : super.paint(paint);

  factory Ellipse.fromJson(Map<String, dynamic> data) {
    return Ellipse.data(
      startPoint: jsonToOffset(data['startPoint'] as Map<String, dynamic>),
      endPoint: jsonToOffset(data['endPoint'] as Map<String, dynamic>),
      A : jsonToOffset(data['A'] as Map<String, dynamic>),
      B : jsonToOffset(data['B'] as Map<String, dynamic>),
      C : jsonToOffset(data['C'] as Map<String, dynamic>),
      D : jsonToOffset(data['D'] as Map<String, dynamic>),
      paint : jsonToPaint(data['paint'] as Map<String, dynamic>),
    );
  }

  Offset startPoint = Offset.zero;
  Offset endPoint = Offset.zero;

  Offset A = Offset.zero;
  Offset B = Offset.zero;
  Offset C = Offset.zero;
  Offset D = Offset.zero;

  Offset get topLeft => Offset(
    min(A.dx,B.dx),
    min(C.dy,D.dy)
  );

  Offset get bottomRight => Offset(
    max(A.dx,B.dx),
    max(C.dy,D.dy)
  );

  @override
  String get contentType => 'Ellipse';

  @override
  void startDraw(Offset startPoint) => this.startPoint = startPoint;

  @override
  void drawing(Offset nowPoint) {
    endPoint = nowPoint;
    A = Offset(endPoint.dx, startPoint.dy);
    B = Offset(startPoint.dx - (startPoint.dx - endPoint.dx), startPoint.dy);
    C = Offset(startPoint.dx, endPoint.dy);
    D = Offset(startPoint.dx, startPoint.dy - (startPoint.dy - endPoint.dy));
  }

  @override
  void draw(Canvas canvas, Size size, bool deeper){
    canvas.drawOval(Rect.fromPoints(topLeft, bottomRight), paint);
  }

  @override
  Ellipse copy() => Ellipse();

  @override
  Map<String, dynamic> toContentJson() {
    return <String, dynamic>{
      'startPoint' : startPoint.toJson(),
      'endPoint' : endPoint.toJson(),
      'A' : A.toJson(),
      'B' : B.toJson(),
      'C' : C.toJson(),
      'D' : D.toJson(),
      'paint' : paint.toJson(),
    };
  }

  @override
  List<Offset> getAnchorPoints(){
    return [A, B, C, D];
  }

  @override
  Offset getClosestAnchor(Offset mouse){
    var aDist = sqrt(pow(mouse.dx - A.dx,2) + pow(mouse.dy - A.dy, 2));
    var bDist = sqrt(pow(mouse.dx - B.dx,2) + pow(mouse.dy - B.dy, 2));
    var cDist = sqrt(pow(mouse.dx - C.dx,2) + pow(mouse.dy - C.dy, 2));
    var dDist = sqrt(pow(mouse.dx - D.dx,2) + pow(mouse.dy - D.dy, 2));
    
    var shortest = min(min(aDist,bDist), min(cDist,dDist));
    
    if (shortest == aDist){return A;}
    else if (shortest == bDist){return B;}
    else if (shortest == cDist){return C;}
    else {return D;}
  }
}