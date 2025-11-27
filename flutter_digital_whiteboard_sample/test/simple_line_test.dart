import 'package:flutter/material.dart';
import 'package:flutter_drawing_board/paint_contents.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_drawing_board/flutter_drawing_board.dart';
import 'package:flutter_drawing_board/src/drawing_controller.dart';

void main() {
  test('Line goes from 0,0 to 100,100', () {
    // 1. Arrange

    final DrawingController _drawingController = DrawingController();
    final SimpleLine _line = SimpleLine();


    // 2. Act

    _drawingController.setStyle(color: Colors.black);
    _line.paint = _drawingController.drawConfig.value.paint;
    _line.startDraw(const Offset(0, 0));
    _line.drawing(const Offset(100, 100));
    _line.toContentJson();
    _drawingController.addContent(_line);


    // 3. Assert

    final list = _drawingController.getJsonList();
    final list0 = Map.fromEntries(list[0].entries);
    final list1 = Map.fromEntries(list0["path"].entries);
    final list2 = list1["steps"];
    expect(list.isEmpty, false);
    expect(Map.fromEntries(list2[0].entries)["x"] == 0.0, true);
    expect(Map.fromEntries(list2[0].entries)["x"] == 0.0, true);
    expect(Map.fromEntries(list2[1].entries)["x"] == 100.0, true);
    expect(Map.fromEntries(list2[1].entries)["x"] == 100.0, true);
  });
}